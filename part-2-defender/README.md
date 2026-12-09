# Part 2: Defender for Cloud and tracing

Post: [Protecting Microsoft Foundry, Part 2](https://cloud-secure.ai/2026/12/09/protecting-microsoft-foundry-part-2/)

## Hunt-FoundryAgentXpiaAlerts.kql

Summarises prompt injection alerts on Microsoft Foundry agents, one row per agent: number of alerts, first and last seen, alert titles and severities.

**Where to run it:** Microsoft Defender XDR > Advanced hunting.

**What it relies on:**
- The Defender for Cloud **AI services** plan enabled on the subscriptions that host Foundry.
- Alerts with the detection source **Security for AI**, such as *A cross or external prompt Injection attack (XPIA) was detected on an AI agent (Preview)*.
- The agent details in `AlertEvidence` (`EntityType == "AIAgent"`), which carry the agent name, agent ID and hosting platform.

**Why it matters:** in our lab these alerts were **Informational**. A queue filtered on Medium and above would not show them. Use the query as it is, or as the basis for a custom detection rule, so the SOC sees them.

**Tested:** Defender XDR advanced hunting, December 2026.

## Credit

Seán O'Farrell - [https://cloud-secure.ai/](https://cloud-secure.ai/)
