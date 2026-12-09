<#
.SYNOPSIS
    Lists Microsoft Entra agent identity blueprints, their owners, sponsors and agent identities,
    and flags blueprints with no owner or no sponsor.

.DESCRIPTION
    Microsoft Foundry creates Entra agent identity blueprints and agent identities for you.
    In our lab, both blueprints Foundry created had 0 owners and 0 sponsors, so nobody was
    accountable for them. This read-only script inventories every blueprint in the tenant
    (or those matching -NameFilter) and reports the governance gaps.

    Uses Microsoft Graph beta endpoints (Agent ID is in preview):
      GET /beta/applications/microsoft.graph.agentIdentityBlueprint
      GET /beta/applications/{id}/owners
      GET /beta/applications/{id}/microsoft.graph.agentIdentityBlueprint/sponsors
      GET /beta/servicePrincipals/microsoft.graph.agentIdentity

.PARAMETER NameFilter
    Optional. Only report blueprints whose display name contains this text (for example "contoso").

.PARAMETER OutputPath
    Optional. Path to a CSV file for the results.

.EXAMPLE
    .\Get-AgentIdentityGovernance.ps1 -NameFilter "contoso" -OutputPath .\agent-governance.csv

.NOTES
    Author:   Seán O'Farrell
    Website:  https://cloud-secure.ai/
    Series:   Protecting Microsoft Foundry, Part 3
    Requires: Microsoft.Graph.Authentication module
    Permissions (delegated, read only): AgentIdentityBlueprint.Read.All, AgentIdentity.Read.All, Application.Read.All
    Role:     Non-owners need a supported Entra role, for example Agent ID Administrator (read).
    Status:   Graph beta APIs - test in a lab tenant first.
#>
[CmdletBinding()]
param(
    [string]$NameFilter,
    [string]$OutputPath
)

$ErrorActionPreference = 'Stop'
$scopes = @('AgentIdentityBlueprint.Read.All', 'AgentIdentity.Read.All', 'Application.Read.All')

function Get-GraphAll {
    param([string]$Uri)
    $items = @()
    while ($Uri) {
        $resp = Invoke-MgGraphRequest -Method GET -Uri $Uri -Headers @{ 'OData-Version' = '4.0' }
        if ($resp.value) { $items += $resp.value }
        $Uri = $resp.'@odata.nextLink'
    }
    return $items
}

function Get-Names {
    param($Objects)
    if (-not $Objects) { return '' }
    ($Objects | ForEach-Object { if ($_.userPrincipalName) { $_.userPrincipalName } elseif ($_.displayName) { $_.displayName } else { $_.id } }) -join '; '
}

try {
    if (-not (Get-Module -ListAvailable -Name Microsoft.Graph.Authentication)) {
        throw 'Microsoft.Graph.Authentication module not found. Install-Module Microsoft.Graph.Authentication -Scope CurrentUser'
    }
    if (-not (Get-MgContext)) {
        Write-Host '🔐 Connecting to Microsoft Graph...' -ForegroundColor Cyan
        Connect-MgGraph -Scopes $scopes -NoWelcome
    }

    Write-Host '🔎 Reading agent identity blueprints...' -ForegroundColor Cyan
    $blueprints = Get-GraphAll -Uri 'https://graph.microsoft.com/beta/applications/microsoft.graph.agentIdentityBlueprint'
    if ($NameFilter) { $blueprints = $blueprints | Where-Object { $_.displayName -like "*$NameFilter*" } }

    Write-Host '🔎 Reading agent identities...' -ForegroundColor Cyan
    $identities = Get-GraphAll -Uri 'https://graph.microsoft.com/beta/servicePrincipals/microsoft.graph.agentIdentity'

    $results = foreach ($bp in $blueprints) {
        $owners   = Get-GraphAll -Uri "https://graph.microsoft.com/beta/applications/$($bp.id)/owners"
        $sponsors = Get-GraphAll -Uri "https://graph.microsoft.com/beta/applications/$($bp.id)/microsoft.graph.agentIdentityBlueprint/sponsors"
        # agentIdentityBlueprintId may hold the blueprint appId or object id, so match both
        $linked   = @($identities | Where-Object { $_.agentIdentityBlueprintId -in @($bp.appId, $bp.id) })

        $issues = @()
        if (@($owners).Count -eq 0)   { $issues += 'No owner' }
        if (@($sponsors).Count -eq 0) { $issues += 'No sponsor' }

        [pscustomobject]@{
            Blueprint        = $bp.displayName
            AppId            = $bp.appId
            ObjectId         = $bp.id
            Created          = $bp.createdDateTime
            Owners           = @($owners).Count
            OwnerNames       = Get-Names $owners
            Sponsors         = @($sponsors).Count
            SponsorNames     = Get-Names $sponsors
            AgentIdentities  = $linked.Count
            IdentityNames    = ($linked.displayName -join '; ')
            Issues           = if ($issues) { $issues -join ', ' } else { 'OK' }
        }
    }

    $results | Sort-Object Issues, Blueprint | Format-Table Blueprint, Owners, Sponsors, AgentIdentities, Issues -AutoSize

    if ($OutputPath) {
        $results | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8
        Write-Host "💾 Results written to $OutputPath" -ForegroundColor Green
    }

    $gaps = @($results | Where-Object { $_.Issues -ne 'OK' })
    Write-Host ''
    Write-Host '📊 Summary' -ForegroundColor Cyan
    Write-Host "   Blueprints checked:        $(@($results).Count)"
    Write-Host "   Agent identities found:    $(@($identities).Count)"
    if ($gaps.Count -gt 0) {
        Write-Host "   ⚠️  Blueprints with gaps:   $($gaps.Count)" -ForegroundColor Yellow
        Write-Host '   Assign owners and sponsors in Entra ID > Agents > Agent blueprints > Owners and sponsors.' -ForegroundColor Yellow
    } else {
        Write-Host '   ✅ Every blueprint has at least one owner and one sponsor.' -ForegroundColor Green
    }
}
catch {
    Write-Host "❌ $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
