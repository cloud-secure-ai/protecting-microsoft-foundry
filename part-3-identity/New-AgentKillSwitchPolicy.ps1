<#
.SYNOPSIS
    Creates a Conditional Access "kill switch" policy that blocks selected Microsoft Entra agent
    identities from all resources. Created in report-only by default.

.DESCRIPTION
    Conditional Access for agents (preview) can block an agent identity from getting tokens.
    For agents, Block access is the only grant control available.

    Important (from our lab): this only stops calls the agent makes with its OWN agent identity.
    Foundry tools that use "managed identity" authentication sign in as the Foundry project's
    managed identity, which Conditional Access does not cover. Run Find-FoundryToolIdentitySignIns.kql
    first, and keep an RBAC kill switch (remove the project identity's role) for those tools.

    The script is idempotent: if a policy with the same name exists, it reports it and stops.
    Use -ExportExisting to save the JSON of an existing policy (for example one built in the portal)
    so you can compare or keep it in source control.

.PARAMETER PolicyName
    Display name for the policy. Default: Contoso-Agent-Kill-Switch

.PARAMETER AgentIdentityIds
    Object IDs of the agent identities (or agent blueprint principals) to block.

.PARAMETER State
    reportOnly (default), enabled or disabled.

.PARAMETER ExportExisting
    Export the existing policy named -PolicyName to -ExportPath instead of creating one.

.PARAMETER ExportPath
    JSON file for -ExportExisting. Default: .\<PolicyName>.json

.EXAMPLE
    .\New-AgentKillSwitchPolicy.ps1 -AgentIdentityIds '<object-id-1>','<object-id-2>' -WhatIf

.EXAMPLE
    .\New-AgentKillSwitchPolicy.ps1 -AgentIdentityIds '<object-id-1>' -State reportOnly

.EXAMPLE
    .\New-AgentKillSwitchPolicy.ps1 -PolicyName 'Contoso-Agent-Kill-Switch' -ExportExisting

.NOTES
    Author:   Seán O'Farrell
    Website:  https://cloud-secure.ai/
    Series:   Protecting Microsoft Foundry, Part 3
    Requires: Microsoft.Graph.Authentication module
    Permissions (delegated): Policy.Read.All, Policy.ReadWrite.ConditionalAccess
    Role:     Conditional Access Administrator
    Status:   Graph beta schema (conditionalAccessClientApplications.includeAgentIdServicePrincipals).
              Test in a lab tenant first and compare with a portal-built policy using -ExportExisting.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$PolicyName = 'Contoso-Agent-Kill-Switch',
    [string[]]$AgentIdentityIds,
    [ValidateSet('reportOnly', 'enabled', 'disabled')]
    [string]$State = 'reportOnly',
    [switch]$ExportExisting,
    [string]$ExportPath
)

$ErrorActionPreference = 'Stop'
$base = 'https://graph.microsoft.com/beta/identity/conditionalAccess/policies'
$stateMap = @{ reportOnly = 'enabledForReportingButNotEnforced'; enabled = 'enabled'; disabled = 'disabled' }

try {
    if (-not (Get-Module -ListAvailable -Name Microsoft.Graph.Authentication)) {
        throw 'Microsoft.Graph.Authentication module not found. Install-Module Microsoft.Graph.Authentication -Scope CurrentUser'
    }
    if (-not (Get-MgContext)) {
        Write-Host '🔐 Connecting to Microsoft Graph...' -ForegroundColor Cyan
        Connect-MgGraph -Scopes 'Policy.Read.All', 'Policy.ReadWrite.ConditionalAccess' -NoWelcome
    }

    $filter = [uri]::EscapeDataString("displayName eq '$PolicyName'")
    $existing = (Invoke-MgGraphRequest -Method GET -Uri "$($base)?`$filter=$filter").value

    if ($ExportExisting) {
        if (-not $existing) { throw "No policy named '$PolicyName' found." }
        if (-not $ExportPath) { $ExportPath = Join-Path (Get-Location) "$PolicyName.json" }
        $existing[0] | ConvertTo-Json -Depth 20 | Set-Content -Path $ExportPath -Encoding UTF8
        Write-Host "💾 Exported '$PolicyName' to $ExportPath" -ForegroundColor Green
        return
    }

    if ($existing) {
        Write-Host "ℹ️  A policy named '$PolicyName' already exists (state: $($existing[0].state)). Nothing changed." -ForegroundColor Yellow
        return
    }

    if (-not $AgentIdentityIds -or $AgentIdentityIds.Count -eq 0) {
        throw 'Provide at least one agent identity object ID with -AgentIdentityIds. The policy is never created for all agents by this script.'
    }

    $body = @{
        displayName   = $PolicyName
        state         = $stateMap[$State]
        conditions    = @{
            users              = @{ includeUsers = @('None') }
            applications       = @{ includeApplications = @('All') }
            clientApplications = @{ includeAgentIdServicePrincipals = $AgentIdentityIds }
        }
        grantControls = @{
            operator        = 'OR'
            builtInControls = @('block')
        }
    }

    Write-Host "🛡️  Policy:  $PolicyName" -ForegroundColor Cyan
    Write-Host "   State:   $State ($($stateMap[$State]))"
    Write-Host "   Agents:  $($AgentIdentityIds.Count) agent identity object ID(s)"
    Write-Host '   Targets: All resources | Grant: Block access'

    if ($PSCmdlet.ShouldProcess($PolicyName, 'Create Conditional Access policy for agents')) {
        $created = Invoke-MgGraphRequest -Method POST -Uri $base -Body ($body | ConvertTo-Json -Depth 10) -ContentType 'application/json'
        Write-Host "✅ Created '$($created.displayName)' (id $($created.id)) in state $($created.state)." -ForegroundColor Green
        if ($State -eq 'reportOnly') {
            Write-Host '   Check the sign-in logs (Report-only tab) before switching it On.' -ForegroundColor Cyan
        }
    }
}
catch {
    Write-Host "❌ $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
