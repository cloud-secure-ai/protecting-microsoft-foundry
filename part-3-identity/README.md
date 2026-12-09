# Part 3: Identity

Post: [Protecting Microsoft Foundry, Part 3](https://cloud-secure.ai/2026/12/09/protecting-microsoft-foundry-part-3/)

The key lesson from the lab: **check which identity your tools really use before you rely on a kill switch.** A Foundry tool set to managed identity authentication signs in as the Foundry project's managed identity, not the agent's Entra agent identity, so Conditional Access for agents does not apply to it.

Suggested order:

1. `Get-AgentIdentityGovernance.ps1` - find the blueprints and agent identities Foundry created, and who owns them.
2. `Find-FoundryToolIdentitySignIns.kql` - see which identity your tools sign in with and what they reach.
3. `New-AgentKillSwitchPolicy.ps1` - a Conditional Access kill switch for calls made with the agent's own identity.
4. For tools that use the project's managed identity, your kill switch is the Azure role assignment: remove it, and access stops (about five minutes in our lab).

## Get-AgentIdentityGovernance.ps1 (read only)

```powershell
.\Get-AgentIdentityGovernance.ps1 -NameFilter "contoso" -OutputPath .\agent-governance.csv
```

- Lists every agent identity blueprint (or those matching `-NameFilter`), its owners, sponsors and linked agent identities.
- Flags blueprints with **no owner** or **no sponsor**.
- Permissions: AgentIdentityBlueprint.Read.All, AgentIdentity.Read.All, Application.Read.All (delegated). Non-owners need a supported Entra role such as Agent ID Administrator.

## Find-FoundryToolIdentitySignIns.kql

Run in Defender XDR > Advanced hunting. Lists sign-ins by Foundry project managed identities (`<account>/projects/<project>`), the resources they reached and any error codes.

**Tested:** Defender XDR advanced hunting, December 2026.

## New-AgentKillSwitchPolicy.ps1

```powershell
# Preview what would be created
.\New-AgentKillSwitchPolicy.ps1 -AgentIdentityIds '<agent-identity-object-id>' -WhatIf

# Create in report-only
.\New-AgentKillSwitchPolicy.ps1 -AgentIdentityIds '<agent-identity-object-id>'

# Export a policy you built in the portal, to compare or keep in source control
.\New-AgentKillSwitchPolicy.ps1 -PolicyName 'Contoso-Agent-Kill-Switch' -ExportExisting
```

- Targets only the agent identities you pass in, all resources, grant **Block access** (the only grant control for agents).
- Report-only by default. Check the sign-in logs before you switch it On.
- Idempotent: if a policy with the same name exists, it reports it and changes nothing.
- Permissions: Policy.Read.All, Policy.ReadWrite.ConditionalAccess. Role: Conditional Access Administrator.

**Status:** both PowerShell scripts use Microsoft Graph beta APIs for Agent ID and Conditional Access for agents, which are in preview. Test in a lab tenant first.

## Credit

Seán O'Farrell - [https://cloud-secure.ai/](https://cloud-secure.ai/)
