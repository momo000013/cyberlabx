# CyberLabX

Practical IT and security reference: how things work, command cheat sheets, generic scripts and online tools, all checked against official sources.

Site: https://cyberlabx.ch

## Layout

| Path | Content |
|---|---|
| `content/<section>/*.md` | One page per file (learn, commands, scripts, troubleshoot, harden, tools, training) |
| `content/plan.yaml` | The planned pages, shown as "Coming soon" until written |
| `scripts/` | Generic scripts (PowerShell, Bash, PowerCLI, T-SQL) |
| `site/` | Theme (`style.css`), `site.js`, "Under construction" page |
| `build.py` | Builds the site into `_site/` |
| `tools/make_pdf.py` | Makes the downloadable PDF of each guide (run after `build.py`) |
| `tools/check_clean.py` | Fails the build if a forbidden name appears |

## Build

```bash
pip install -r requirements.txt
python build.py
```

While `construction: true` is set in `config.yaml`, the public site shows only the "Under construction" page and the full site is built into `_preview/`.

## Tests

`tests/Invoke-ClxScriptTests.ps1` checks the logic of every PowerShell script against simulated AD, Exchange, DHCP, CIM and vCenter answers. It runs on every push. Bash scripts are syntax-checked and were run on a real Ubuntu host. These tests do not replace a run in a lab against real systems.

```bash
pwsh -NoProfile -File tests/Invoke-ClxScriptTests.ps1
```

## Writing a page

See [content/README.md](content/README.md).

## Rules

- Every page links its official sources and shows the date it was verified.
- Scripts are generic and commented. Example names use `cyberlabx.lab`, `CLX-DC01`, `CLX-EX01`… never a real company.
- Scripts are read-only by default. Anything that changes a system needs an explicit switch.
- Commands and scripts are provided as is: test them before using them in production.
