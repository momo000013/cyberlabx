---
title: "Microsoft Defender for Endpoint basics"
summary: "Onboarding, antivirus modes, attack surface reduction rules and EDR in block mode."
tldr: "Onboard devices, keep Defender Antivirus in active mode where you can, start ASR rules in Audit and move them to Block. With another antivirus, EDR in block mode (Plan 2) still remediates."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · ASR rules overview", url: "https://learn.microsoft.com/en-us/defender-endpoint/attack-surface-reduction-rules-overview"}
  - {title: "Microsoft Learn · EDR in block mode", url: "https://learn.microsoft.com/en-us/defender-endpoint/edr-in-block-mode"}
  - {title: "Microsoft Learn · Antivirus compatibility", url: "https://learn.microsoft.com/en-us/defender-endpoint/microsoft-defender-antivirus-compatibility"}
---

## Antivirus state

```powershell run
Get-MpComputerStatus | Select-Object AMRunningMode, RealTimeProtectionEnabled, AntivirusSignatureLastUpdated
```

| AMRunningMode | Meaning |
|---|---|
| Normal | Active mode |
| Passive | Another antivirus is primary |
| EDR Block Mode | Passive, but EDR can still remediate |

Network protection and ASR rules need Defender Antivirus in **active** mode.

## ASR rules: Audit, then Block

1. Plan the rules and the deployment rings.
2. Set them to **Audit**, read the reports, add exclusions.
3. Move to **Block** (or Warn), one ring after the other.
4. Keep watching for false positives.

The *standard protection* rules can usually go to Block without long testing. Action values in PowerShell: `0` disabled, `1` block, `2` audit, `6` warn.

```powershell run
(Get-MpPreference).AttackSurfaceReductionRules_Ids
(Get-MpPreference).AttackSurfaceReductionRules_Actions
```
