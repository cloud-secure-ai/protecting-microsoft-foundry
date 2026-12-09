# Protecting Microsoft Foundry

Companion scripts and hunting queries for the cloud-secure.ai series **Protecting Microsoft Foundry**: one Contoso agent, one controlled and benign simulated attack, four layers of protection.

Start with the [series guide](https://cloud-secure.ai/2026/12/10/protecting-microsoft-foundry-series-guide/).

| Part | Topic | Post |
|---|---|---|
| 1 | Guardrails | [Part 1](https://cloud-secure.ai/2026/12/10/protecting-microsoft-foundry-part-1/) |
| 2 | Defender for Cloud and tracing | [Part 2](https://cloud-secure.ai/2026/12/10/protecting-microsoft-foundry-part-2/) |
| 3 | Identity: Entra Agent ID, least privilege, kill switches | [Part 3](https://cloud-secure.ai/2026/12/10/protecting-microsoft-foundry-part-3/) |
| 4 | Purview | [Part 4](https://cloud-secure.ai/2026/12/10/protecting-microsoft-foundry-part-4/) |

## What is in this repo

This repo contains **protection and verification material only**: configuration checks, hunting queries and kill switches. It does not contain anything that plants or runs an attack. To test your own agents, use Microsoft's AI Red Teaming Agent in Microsoft Foundry.

| Folder | File | What it does | Status |
|---|---|---|---|
| part-2-defender | `Hunt-FoundryAgentXpiaAlerts.kql` | Summarises Defender for Cloud prompt injection alerts per Foundry agent | Tested in Defender XDR advanced hunting |
| part-3-identity | `Find-FoundryToolIdentitySignIns.kql` | Shows which identity your Foundry tools really sign in with | Tested in Defender XDR advanced hunting |
| part-3-identity | `Get-AgentIdentityGovernance.ps1` | Lists agent blueprints and identities and flags missing owners and sponsors (read only) | Graph beta: test in a lab first |
| part-3-identity | `New-AgentKillSwitchPolicy.ps1` | Creates a report-only Conditional Access block policy for selected agent identities | Graph beta: test in a lab first |

More scripts are added as each part is tested.

## Before you run anything

- Run in a lab or test tenant first. Agent ID, Conditional Access for agents and several Foundry features are in preview, and the Graph beta APIs can change.
- The PowerShell scripts support `-WhatIf` where they change anything, and never target all agents by default.
- No tenant, subscription or object IDs are stored in the scripts. Pass your own values as parameters.

## Credit

Companion repo for the [cloud-secure.ai](https://cloud-secure.ai/) blog by Seán O'Farrell.
