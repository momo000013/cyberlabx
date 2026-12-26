---
title: "Incident report template"
summary: "A ready-to-copy structure for a security incident report: facts, timeline, impact, causes and actions, written so that management and technical teams can both use it."
tldr: "Write facts, not guesses. Mark each statement as confirmed or assumed, keep times in one time zone, name roles rather than people, and end with actions that have an owner and a date."
verified: 2026-12-26
sources:
  - {title: "NIST SP 800-61 Rev. 3 · Incident Response Recommendations", url: "https://csrc.nist.gov/pubs/sp/800/61/r3/final"}
  - {title: "Swiss NCSC · Report a cyber incident", url: "https://www.report.ncsc.admin.ch/"}
---

## Before you start

- You need: the incident log, the alerts and the names of the roles involved.
- Good to know: a report can be requested by insurers, auditors or authorities. Legal deadlines depend on your country and sector, check them on the first day.

## Template

```text
1. SUMMARY (5 lines at most)
   What happened, when it was found, current state (open / contained / closed).

2. SCOPE
   Systems affected:
   Accounts affected:
   Data affected (type, volume, confirmed or assumed):

3. TIMELINE (one time zone, state which)
   Date time | What was seen or done | Source (log, person) | Confirmed / assumed

4. IMPACT
   Services stopped and for how long:
   People or customers concerned:
   Known cost:            (write "unknown" if unknown)

5. CAUSE
   Initial access:        (confirmed / assumed / unknown)
   What let it spread:
   What detected it, and what should have:

6. ACTIONS ALREADY TAKEN
   Containment:
   Eradication:
   Recovery:

7. NOTIFICATIONS
   Who was told, when, by which channel:
   Authorities (CERT, police, data protection):

8. FOLLOW-UP
   Action | Owner (role) | Due date | State
```

## Writing rules

- Keep "unknown" when you do not know. An empty field reads like a zero.
- One fact per line in the timeline, with its source.
- No blame: describe the control that failed, not the person.
- Store the report where the attacker cannot read it, and limit who receives it.
