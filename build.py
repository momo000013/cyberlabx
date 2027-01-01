"""Builds the CyberLabX static site: content/<section>/*.md + scripts/ -> _site/.

Page front matter (YAML between --- lines):
  title, summary, tldr, verified (YYYY-MM-DD), draft (true = not built),
  sources: [{title, url}], related: [path, ...]

Special blocks in the Markdown body:
  ```powershell run        -> labelled "Run" (command to execute)
  ```powershell extract    -> labelled "Script extract"
  ```bash danger           -> labelled "Danger" (destructive)
  :::cards ... :::         -> numbered cheat-sheet cards, see content/README.md
"""
from __future__ import annotations

import base64
import datetime as dt
import hashlib
import html
import json
import re
import shutil
from pathlib import Path

import markdown
import yaml

ROOT = Path(__file__).parent
OUT = ROOT / "_site"
CFG = yaml.safe_load((ROOT / "config.yaml").read_text(encoding="utf-8"))
esc = html.escape
GROUPS = yaml.safe_load((ROOT / "content" / "groups.yaml").read_text(encoding="utf-8")) if (ROOT / "content" / "groups.yaml").exists() else {}
LABELS = {"run": "Run", "extract": "Script extract", "danger": "Danger", "script": "Full script"}
REPO = "https://github.com/momo000013/cyberlabx/blob/main/"
LANG = {".ps1": "powershell", ".sql": "sql", ".sh": "bash"}
# Official documentation linked from script pages, chosen by keywords found in the script
SCRIPT_SOURCES = [
    ("hijacking-the-windows-marebackup", "SCRT blog · Hijacking the Windows MareBackup scheduled task (Clément Labro, 20 May 2025)", "https://blog.scrt.ch/2025/05/20/hijacking-the-windows-marebackup-scheduled-task-for-privilege-escalation/"),
    ("hijacking-the-windows-marebackup", "Microsoft Learn · CreateProcessW (search order)", "https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-createprocessw"),
    ("Get-MgDirectoryRole", "Microsoft Learn · Get-MgDirectoryRoleMember", "https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.identity.directorymanagement/get-mgdirectoryrolemember"),
    ("Get-MgReportAuthenticationMethodUserRegistrationDetail", "Microsoft Learn · user registration details", "https://learn.microsoft.com/en-us/graph/api/authenticationmethodsroot-list-userregistrationdetails"),
    ("Connect-MgGraph", "Microsoft Learn · Connect-MgGraph", "https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.authentication/connect-mggraph"),
    ("Get-MgReportAuthenticationMethodUserRegistrationDetail", "Microsoft Learn · userRegistrationDetails resource", "https://learn.microsoft.com/en-us/graph/api/resources/userregistrationdetails"),
    ("Get-MgIdentityConditionalAccessPolicy", "Microsoft Learn · Get-MgIdentityConditionalAccessPolicy", "https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.identity.signins/get-mgidentityconditionalaccesspolicy"),
    ("_dmarc", "RFC 9989 · DMARC", "https://www.rfc-editor.org/rfc/rfc9989"),
    ("v=spf1", "RFC 7208 · SPF", "https://www.rfc-editor.org/rfc/rfc7208"),
    ("Resolve-DnsName", "Microsoft Learn · Resolve-DnsName", "https://learn.microsoft.com/en-us/powershell/module/dnsclient/resolve-dnsname"),
    ("SslStream", "Microsoft Learn · SslStream", "https://learn.microsoft.com/en-us/dotnet/api/system.net.security.sslstream"),
    ("msPKI-Certificate-Name-Flag", "Microsoft Learn · MS-CRTD msPKI-Certificate-Name-Flag", "https://learn.microsoft.com/en-us/openspecs/windows_protocols/ms-crtd/1192823c-d839-4bc3-9b6b-fa8c53507ae1"),
    ("msPKI-Enrollment-Flag", "Microsoft Learn · MS-CRTD msPKI-Enrollment-Flag", "https://learn.microsoft.com/en-us/openspecs/windows_protocols/ms-crtd/ec71fd43-61c2-407b-83c9-b52272dec8a1"),
    ("Certificate-Enrollment", "Microsoft Learn · Certificate-Enrollment extended right", "https://learn.microsoft.com/en-us/windows/win32/adschema/r-certificate-enrollment"),
    ("pKIEnrollmentService", "Microsoft Learn · MS-WCCE directory objects", "https://learn.microsoft.com/en-us/openspecs/windows_protocols/ms-wcce/81883f19-c04b-4b65-9894-de06e16cbc70"),
    ("Smart Card Logon", "Microsoft Learn · Smart card logon with third-party CAs", "https://learn.microsoft.com/en-us/troubleshoot/windows-server/certificates-and-public-key-infrastructure-pki/enabling-smart-card-logon-third-party-certification-authorities"),
    ("ActiveDirectory", "Microsoft Learn · ActiveDirectory module", "https://learn.microsoft.com/en-us/powershell/module/activedirectory/"),
    ("DhcpServer", "Microsoft Learn · DhcpServer module", "https://learn.microsoft.com/en-us/powershell/module/dhcpserver/"),
    ("Get-Mailbox", "Microsoft Learn · Exchange PowerShell", "https://learn.microsoft.com/en-us/powershell/exchange/exchange-management-shell"),
    ("Get-CimInstance", "Microsoft Learn · Get-CimInstance", "https://learn.microsoft.com/en-us/powershell/module/cimcmdlets/get-ciminstance"),
    ("Invoke-Command", "Microsoft Learn · Invoke-Command", "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/invoke-command"),
    ("Test-NetConnection", "Microsoft Learn · Test-NetConnection", "https://learn.microsoft.com/en-us/powershell/module/nettcpip/test-netconnection"),
    ("Get-LocalGroupMember", "Microsoft Learn · Get-LocalGroupMember", "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.localaccounts/get-localgroupmember"),
    ("Cert:", "Microsoft Learn · Certificate provider", "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/about/about_certificate_provider"),
    ("Connect-VIServer", "Broadcom Developer · VMware PowerCLI", "https://developer.broadcom.com/powercli"),
    ("backupset", "Microsoft Learn · backupset (msdb)", "https://learn.microsoft.com/en-us/sql/relational-databases/system-tables/backupset-transact-sql"),
    ("FILEPROPERTY", "Microsoft Learn · FILEPROPERTY", "https://learn.microsoft.com/en-us/sql/t-sql/functions/fileproperty-transact-sql"),
    ("sshd -T", "man7.org · sshd_config(5)", "https://man7.org/linux/man-pages/man5/sshd_config.5.html"),
    ("ss -H", "man7.org · ss(8)", "https://man7.org/linux/man-pages/man8/ss.8.html"),
    ("Get-DfsrBacklog", "Microsoft Learn · Get-DfsrBacklog", "https://learn.microsoft.com/en-us/powershell/module/dfsr/get-dfsrbacklog"),
    ("Get-DfsrConnection", "Microsoft Learn · Get-DfsrConnection", "https://learn.microsoft.com/en-us/powershell/module/dfsr/get-dfsrconnection"),
    ("Get-DfsrMembership", "Microsoft Learn · Get-DfsrMembership", "https://learn.microsoft.com/en-us/powershell/module/dfsr/get-dfsrmembership"),
    ("Get-DfsReplicationGroup", "Microsoft Learn · Get-DfsReplicationGroup", "https://learn.microsoft.com/en-us/powershell/module/dfsr/get-dfsreplicationgroup"),
    ("'DFS Replication'", "Microsoft Learn · DFSR event ID 2213", "https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/dfsr-event-id-2213"),
    ("'DFS Replication'", "Microsoft Learn · DFSR no longer replicates files (events 2212, 2104, 2004)", "https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/distributed-file-system-replication-not-replicate-files"),
    ("Get-WinEvent", "Microsoft Learn · Get-WinEvent", "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent"),
    ("GroupPolicy", "Microsoft Learn · GroupPolicy module", "https://learn.microsoft.com/en-us/powershell/module/grouppolicy/"),
    ("DnsServer", "Microsoft Learn · DnsServer module", "https://learn.microsoft.com/en-us/powershell/module/dnsserver/"),
    ("Get-NetTCPConnection", "Microsoft Learn · Get-NetTCPConnection", "https://learn.microsoft.com/en-us/powershell/module/nettcpip/get-nettcpconnection"),
    ("Win32_UserProfile", "Microsoft Learn · Win32_UserProfile", "https://learn.microsoft.com/en-us/previous-versions/windows/desktop/legacy/ee886409(v=vs.85)"),
    ("ScheduledTask", "Microsoft Learn · ScheduledTasks module", "https://learn.microsoft.com/en-us/powershell/module/scheduledtasks/"),
    ("SmbShare", "Microsoft Learn · SmbShare module", "https://learn.microsoft.com/en-us/powershell/module/smbshare/"),
    ("Get-SecureBootUEFI", "Microsoft Support · KB5068202 Secure Boot registry keys", "https://support.microsoft.com/en-us/help/5068202"),
    ("Set-AuthenticodeSignature", "Microsoft Learn · Set-AuthenticodeSignature", "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/set-authenticodesignature"),
    ("rdpsign", "Microsoft Learn · rdpsign", "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/rdpsign"),
    ("Get-FileHash", "Microsoft Learn · Get-FileHash", "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/get-filehash"),
    ("RandomNumberGenerator", "Microsoft Learn · RandomNumberGenerator", "https://learn.microsoft.com/en-us/dotnet/api/system.security.cryptography.randomnumbergenerator"),
    ("IMAPI2FS", "Microsoft Learn · IFileSystemImage (IMAPI2)", "https://learn.microsoft.com/en-us/windows/win32/api/imapi2fs/nn-imapi2fs-ifilesystemimage"),
    ("known_exploited_vulnerabilities", "CISA · Known Exploited Vulnerabilities Catalog", "https://www.cisa.gov/known-exploited-vulnerabilities-catalog"),
    ("Get-MailboxDatabaseCopyStatus", "Microsoft Learn · Get-MailboxDatabaseCopyStatus", "https://learn.microsoft.com/en-us/powershell/module/exchange/get-mailboxdatabasecopystatus"),
    ("Get-MessageTrackingLog", "Microsoft Learn · Get-MessageTrackingLog", "https://learn.microsoft.com/en-us/powershell/module/exchange/get-messagetrackinglog"),
    ("RemoteDesktop", "Microsoft Learn · RemoteDesktop module", "https://learn.microsoft.com/en-us/powershell/module/remotedesktop/"),
    ("Get-EsxCli", "Broadcom Developer · Get-EsxCli", "https://developer.broadcom.com/powercli"),
    ("Posh-SSH", "GitHub · Posh-SSH documentation", "https://github.com/darkoperator/Posh-SSH/tree/master/docs"),
    ("LmPackageName", "Microsoft Learn · Event 4624", "https://learn.microsoft.com/en-us/windows/security/threat-protection/auditing/event-4624"),
    ("Get-Acl", "Microsoft Learn · Get-Acl", "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/get-acl"),
    ("msLAPS-PasswordExpirationTime", "Microsoft Learn · Windows LAPS schema and rights extensions", "https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-technical-reference"),
    ("krbtgt", "Microsoft Learn · AD Forest Recovery: reset the krbtgt password", "https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/manage/forest-recovery-guide/ad-forest-recovery-reset-the-krbtgt-password"),
    ("Get-VBRRestorePoint", "Veeam Help Center · Get-VBRRestorePoint", "https://helpcenter.veeam.com/docs/vbr/powershell/get-vbrrestorepoint.html"),
    ("sysjobhistory", "Microsoft Learn · dbo.sysjobhistory", "https://learn.microsoft.com/en-us/sql/relational-databases/system-tables/dbo-sysjobhistory-transact-sql"),
    ("PWDCOMPARE", "Microsoft Learn · PWDCOMPARE", "https://learn.microsoft.com/en-us/sql/t-sql/functions/pwdcompare-transact-sql"),
    ("docker inspect", "Docker Docs · docker inspect", "https://docs.docker.com/reference/cli/docker/inspect/"),
    ("Get-VMHost", "Microsoft Learn · Get-VMHost", "https://learn.microsoft.com/en-us/powershell/module/hyper-v/get-vmhost"),
    ("Get-VMSnapshot", "Microsoft Learn · Get-VMSnapshot", "https://learn.microsoft.com/en-us/powershell/module/hyper-v/get-vmsnapshot"),
    ("Get-VHD", "Microsoft Learn · Get-VHD", "https://learn.microsoft.com/en-us/powershell/module/hyper-v/get-vhd"),
    ("Get-VMReplication", "Microsoft Learn · Get-VMReplication", "https://learn.microsoft.com/en-us/powershell/module/hyper-v/get-vmreplication"),
    ("Import-Module Hyper-V", "Microsoft Learn · Hyper-V PowerShell module", "https://learn.microsoft.com/en-us/powershell/module/hyper-v/"),
    ("pvesh get", "Proxmox VE · pvesh(1)", "https://pve.proxmox.com/pve-docs/pvesh.1.html"),
    ("pvesh get", "Proxmox VE · API viewer", "https://pve.proxmox.com/pve-docs/api-viewer/index.html"),
    ("systemctl", "man7.org · systemctl(1)", "https://man7.org/linux/man-pages/man1/systemctl.1.html"),
]


def script_help(text: str) -> dict:
    """Reads the header block of a .ps1/.sql/.sh script into sections."""
    m = re.search(r"<#(.*?)#>", text, re.S) or re.search(r"/\*(.*?)\*/", text, re.S)
    if m:
        head = m.group(1)
    else:  # bash: leading comment lines
        head = "\n".join(re.sub(r"^# ?", "", l) for l in text.splitlines()[1:] if l.startswith("#"))
    sec, cur = {}, None
    for line in head.splitlines():
        k = re.match(r"^\s*\.?(SYNOPSIS|DESCRIPTION|EXAMPLE|NOTES|REQUIREMENTS)\s*$", line)
        if k:
            cur = k.group(1).lower()
            sec.setdefault(cur, []).append([])
            continue
        if cur and not re.match(r"^\s*=+\s*$", line):
            sec[cur][-1].append(line.strip())
    return {k: ["\n".join(x).strip() for x in v] for k, v in sec.items()}


def script_meta(p: Path, rel: str, text: str) -> str:
    """Facts about a script: compatibility, last change, kind of automated test, checksum."""
    import hashlib, subprocess
    changed = subprocess.run(["git", "log", "-1", "--format=%cs", "--", rel], cwd=ROOT, capture_output=True, text=True).stdout.strip()
    req = re.search(r"Requirements:\s*\n(.*?)(?:\n\s*\n|#>|\*/)", text, re.S)
    req = " ".join(req.group(1).split()) if req else {".ps1": "PowerShell", ".sql": "Microsoft SQL Server", ".sh": "Linux, Bash"}[p.suffix]
    tests = (ROOT / "tests" / "Invoke-ClxScriptTests.ps1").read_text(encoding="utf-8")
    if p.suffix == ".sh":
        test = "Syntax check only (bash -n), at every publication"
    elif p.name in tests:
        test = "Simulated test: the logic runs against mock data at every publication. Not a test on real systems."
    else:
        test = "No automated logic test yet. Try it in a lab first."
    rows = [("Compatibility", req), ("Last change", changed or "unknown"), ("Testing", test),
            ("SHA-256", hashlib.sha256(p.read_bytes()).hexdigest())]
    return ('<h2>Validation</h2><table>' + "".join(f"<tr><th>{k}</th><td style=\"overflow-wrap:anywhere\">{esc(v)}</td></tr>" for k, v in rows) + "</table>")


def script_pages(index: list) -> list:
    items = []
    for p in sorted((ROOT / "scripts").rglob("*")):
        if p.suffix not in LANG:
            continue
        text = p.read_text(encoding="utf-8")
        h = script_help(text)
        syn = (h.get("synopsis") or [""])[0]
        rel = p.relative_to(ROOT).as_posix()
        slug = re.sub(r"[^a-z0-9]+", "-", p.stem.lower()).strip("-")
        desc = (h.get("description") or [""])[0]
        para = "".join(f"<p>{esc(x)}</p>" for x in re.split(r"\n\s*\n", desc) if x.strip())
        para = re.sub(r"<p>(.*?)</p>", lambda m: "<p>" + m.group(1).replace("\n", "<br>") + "</p>", para, flags=re.S)
        ex = "".join(f'<div class="code"><div class="bar"><span class="tag run">Run</span>{LANG[p.suffix]}<button class="copy" type="button">copy</button></div><pre><code>{esc(e.splitlines()[0])}</code></pre></div>'
                     + (f"<p class=meta>{esc(' '.join(e.splitlines()[1:]))}</p>" if len(e.splitlines()) > 1 else "")
                     for e in h.get("example", []) if e)
        notes = "".join(f"<p class=meta>{esc(n)}</p>" for n in h.get("notes", []) if n)
        src = [(t, u) for k, t, u in SCRIPT_SOURCES if k in text]
        body = (f'<div class="crumbs"><a href="../index.html">Home</a> / <a href="index.html">Scripts</a></div>'
                f'<article><h1>{esc(p.name)}</h1><div class="tldr"><b>TL;DR</b> {esc(syn)}</div>'
                f'<p><a class="btn" href="{REPO}{rel}" rel="noopener">View / download on GitHub</a></p>'
                f'<h2>What it does</h2>{para}<h2>Examples</h2>{ex}<h2>Notes</h2>{notes}{script_meta(p, rel, text)}'
                f'<h2>Script</h2><div class="code"><div class="bar"><span class="tag script">Full script</span>{LANG[p.suffix]}'
                f'<button class="copy" type="button">copy</button></div><pre><code>{esc(text)}</code></pre></div>'
                f'<div class="sources"><h2>Sources</h2><ul>{"".join(f"<li><a href={chr(34)}{esc(u)}{chr(34)} rel=noopener>{esc(t)}</a></li>" for t, u in src)}</ul></div></article>')
        (OUT / "scripts" / f"{slug}.html").write_text(page(f"{p.name} · {CFG['name']}", body, syn, "../", "scripts"), encoding="utf-8")
        lang = {"powercli": "PowerCLI", "network": "PowerShell · SSH"}.get(p.parent.name, {".ps1": "PowerShell", ".sql": "T-SQL", ".sh": "Bash"}[p.suffix])
        items.append({"slug": slug, "title": p.name, "summary": syn, "lang": lang})
        index.append({"t": p.name, "s": "Scripts", "d": syn, "u": f"scripts/{slug}.html"})
    return items


def code_block(m: re.Match) -> str:
    lang, kind, code = m.group(1), m.group(2), m.group(3).rstrip("\n")
    return (f'\n<div class="code"><div class="bar"><span class="tag {kind}">{LABELS[kind]}</span>{esc(lang)}'
            f'<button class="copy" type="button">copy</button></div><pre><code>{esc(code)}</code></pre></div>\n')


def cards_block(m: re.Match) -> str:
    out, n = [], 0
    for chunk in re.split(r"^## ", m.group(1).strip(), flags=re.M):
        if not chunk.strip():
            continue
        title, *lines = chunk.strip().split("\n")
        n += 1
        rows = []
        for ln in lines:
            if " — " not in ln:
                continue
            cmd, _, note = ln.strip().rpartition(" — ")
            rows.append(f'<div class="row"><code>{esc(cmd.strip())}</code><span>{esc(note.strip())}</span></div>')
        out.append(f'<div class="card"><h3><span class="num">{n:02d}</span>{esc(title.strip())}</h3>{"".join(rows)}</div>')
    return '\n<div class="cards">' + "".join(out) + "</div>\n"


def quiz_block(m: re.Match) -> str:
    """« ? question », « + bonne réponse », « * mauvaise réponse », « > explication ». Sans JavaScript, la réponse se déplie."""
    out = []
    for q in re.split(r"^\? ", m.group(1).strip(), flags=re.M)[1:]:
        head, *lines = [x.strip() for x in q.strip().split("\n") if x.strip()]
        opts = [(x[0] == "+", x[2:]) for x in lines if x[:2] in ("+ ", "* ")]
        why = " ".join(x[2:] for x in lines if x[:2] == "> ")
        if sum(ok for ok, _ in opts) != 1 or len(opts) < 2 or not why:
            raise ValueError(f"quiz: one right answer and an explanation are needed: {head}")
        right = next(t for ok, t in opts if ok)
        out.append(f'<div class="card qz" role="group" aria-label="{esc(head)}"><h3>{esc(head)}</h3>'
                   + "".join(f'<p><button class="btn" type="button"{" data-ok" if ok else ""}>{esc(t)}</button></p>' for ok, t in opts)
                   + f'<details><summary>Answer</summary><p><b>{esc(right)}.</b> {esc(why)}</p></details></div>')
    return '\n<div class="cards quiz">' + "".join(out) + "</div>\n"


ATTACK = yaml.safe_load((ROOT / "data" / "attack_names.yaml").read_text(encoding="utf-8"))


def attack_line(ids: list) -> str:
    """Techniques MITRE ATT&CK du guide ; un code inconnu arrête la construction."""
    if not ids:
        return ""
    return ('<h2>MITRE ATT&amp;CK</h2><p>Techniques this page helps to block, detect or handle:</p><ul>'
            + "".join(f'<li><a href="https://attack.mitre.org/techniques/{i.replace(".", "/")}/" rel="noopener">{i}</a> {esc(ATTACK[i])}</li>' for i in ids) + "</ul>")


def render_md(body: str) -> str:
    body = re.sub(r"```(\w+)[ \t]+(run|extract|danger)\n(.*?)```", code_block, body, flags=re.S)
    body = re.sub(r"^:::quiz\n(.*?)^:::$", quiz_block, body, flags=re.S | re.M)
    body = re.sub(r"^:::cards\n(.*?)^:::$", cards_block, body, flags=re.S | re.M)
    return markdown.markdown(body, extensions=["tables", "toc", "fenced_code"])


def read(p: Path) -> tuple[dict, str]:
    raw = p.read_text(encoding="utf-8")
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", raw, re.S)
    return (yaml.safe_load(m.group(1)) or {}, m.group(2)) if m else ({}, raw)


KEV_URLS = ["https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json",
            "https://raw.githubusercontent.com/cisagov/kev-data/main/known_exploited_vulnerabilities.json"]


def kev_band(n: int = 10) -> str:
    """Scrolling home-page ticker with the newest CISA KEV entries. Built at build time; empty if the feed is unreachable."""
    import urllib.request
    data = None
    for u in KEV_URLS:
        try:
            with urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "cyberlabx-build"}), timeout=20) as r:
                data = json.load(r)
            break
        except Exception:
            continue
    if not data:
        return ""
    vulns = sorted(data.get("vulnerabilities", []), key=lambda v: v.get("dateAdded", ""), reverse=True)[:n]
    items = []
    for v in vulns:
        cve = esc(v.get("cveID", ""))
        rw = ' <span class="kev-rw">ransomware</span>' if v.get("knownRansomwareCampaignUse") == "Known" else ""
        items.append(f'<a class="kev-i" href="https://nvd.nist.gov/vuln/detail/{cve}" rel="noopener">'
                     f'<span class="kev-d">{esc(v.get("dateAdded", "")[5:])}</span> <b>{cve}</b> '
                     f'{esc(v.get("vendorProject", ""))} {esc(v.get("product", ""))}{rw}</a>')
    run = "".join(items)
    copy = run.replace('<a class="kev-i"', '<a tabindex="-1" class="kev-i"')   # clickable, but not a second keyboard stop
    day = lambda d: f"{d[8:10]}.{d[5:7]}"
    # The run is written twice so the CSS animation loops without a gap; the copy is hidden from screen readers.
    return (f'<section class="kev" aria-label="Exploited vulnerabilities, newest first">'
            f'<a class="kev-tag" href="https://www.cisa.gov/known-exploited-vulnerabilities-catalog" rel="noopener" '
            f'title="CISA Known Exploited Vulnerabilities catalog, version {esc(str(data.get("catalogVersion", "")))}">Exploited now</a>'
            f'<span class="kev-chk">latest {day(vulns[0].get("dateAdded", ""))} · checked {day(dt.date.today().isoformat())}</span>'
            f'<div class="kev-win"><div class="kev-track"><div class="kev-run">{run}</div>'
            f'<div class="kev-run" aria-hidden="true">{copy}</div></div></div>'
            f'<a class="kev-more" href="https://exploitwatch.net" rel="noopener">ExploitWatch →</a></section>')

# GoatCounter visit counter (no cookies), shared with the sister sites: the path is prefixed to keep the figures apart.
# The settings must come before count.js. https://www.goatcounter.com/help/domains
STATS = ("<script>window.goatcounter={path:function(p){return 'cyberlabx.ch'+p}}</script>"
         '<script data-goatcounter="https://thethreatwatch.goatcounter.com/count" async src="https://gc.zgo.at/count.js"></script>')


_INLINE = re.search(r"<script>(.*?)</script>", STATS).group(1)
# seuls nos scripts, celui de GoatCounter et la ligne ci-dessus (par son empreinte) peuvent s'exécuter
CSP = ('<meta http-equiv="Content-Security-Policy" content="default-src \'self\'; script-src \'self\' https://gc.zgo.at \'sha256-'
       + base64.b64encode(hashlib.sha256(_INLINE.encode()).digest()).decode()
       + "'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob: https://thethreatwatch.goatcounter.com; font-src 'self' data:; "
       "connect-src 'self' https://cloudflare-dns.com https://thethreatwatch.goatcounter.com; object-src 'none'; base-uri 'self'; form-action 'self'\">\n")


# menu du bas, comme sur les quatre autres sites : cinq colonnes, deux sur téléphone
FOOT = (("Learn", (("learn/index.html", "All lessons"), ("learn/active-directory.html", "Active Directory"), ("learn/dns.html", "DNS"), ("learn/azure-security-basics.html", "Azure security"), ("learn/backup-321.html", "Backups (3-2-1)"))),
        ("Protect and respond", (("harden/index.html", "All guides"), ("harden/cve-to-verified-fix.html", "From a flaw to a fix"), ("harden/phishing-analysis.html", "Analyse a phishing e-mail"), ("harden/incident-first-steps.html", "Incident: first steps"), ("harden/ransomware-response.html", "Ransomware response"))),
        ("Commands", (("commands/index.html", "All commands"), ("commands/powershell-essentials.html", "PowerShell"), ("commands/linux-essentials.html", "Linux"), ("commands/kql.html", "KQL"), ("commands/sophos-xgs-cli.html", "Sophos XGS"))),
        ("Tools and practice", (("tools/toolbox.html", "Toolbox"), ("harden/tabletop-exercises.html", "Tabletop exercises"), ("harden/audit-checklists.html", "Audit checklists"), ("harden/sigma-rules.html", "Sigma rules"))),
        ("About", (("https://thethreatwatch.com/about.html", "About"), ("privacy.html", "Privacy"), ("privacy.html#reuse", "Using our scripts"), ("mailto:", "Report an error"), ("changelog.html", "Changelog"), ("https://thethreatwatch.com/sponsors.html", "Partners & Supporters"))))


# Our five sites and the child online safety banner, same text on every site (home page).
FIVE = """<section class="five" id="our-sites">
<h2>One project, five free sites</h2>
<p>CyberLabX is part of a family of five free sites about cybersecurity. Each one covers one subject, and The Threat Watch brings them together.</p>
<ul><li><a href="https://thethreatwatch.com/"><i style="background:#e6edf3"></i><b>The Threat Watch</b><small>The entry page: the world, Europe and Switzerland at a glance.</small></a></li><li><a href="https://exploitwatch.net/"><i style="background:#58a6ff"></i><b>ExploitWatch</b><small>Attacks, ransomware and exploited flaws worldwide.</small></a></li><li><a href="https://aithreatwatch.net/"><i style="background:#a78bfa"></i><b>AI Threat Watch</b><small>Attacks that use AI, and flaws in AI tools.</small></a></li><li><a href="https://swissthreatwatch.ch/"><i style="background:#2dd4bf"></i><b>Swiss Threat Watch</b><small>Cyber threats in Switzerland, canton by canton.</small></a></li><li><span aria-current="true"><i style="background:#10b981"></i><b>CyberLabX</b><small>Practical guides, commands and scripts for IT and security.</small><em>● You are here</em></span></li></ul>
</section>
<a class="csafe" href="https://thethreatwatch.com/child-online-safety/"><svg viewBox="0 0 24 24" width="34" height="34" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linejoin="round" stroke-linecap="round" aria-hidden="true"><path d="M12 3l7.5 2.8v5.6c0 4.6-3.1 7.900-7.5 9.600-4.400-1.700-7.500-5-7.500-9.600V5.800z"/><path d="M8.800 12l2.300 2.300 4.200-4.500"/></svg><div><b>We support the fight against child abuse online</b><span>Report illegal content, help Europol identify an object, or find help.</span></div><span class="go">See how you can help →</span></a>
"""


def foot(root: str) -> str:
    def url(u: str) -> str:
        if u == "mailto:":
            return f"mailto:{CFG['contact']}?subject=Correction%20CyberLabX"
        return u if u.startswith("https:") else root + u
    return "".join(f'<div class="fc"><h2>{esc(t)}</h2><ul>' + "".join(f'<li><a href="{esc(url(u))}">{esc(n)}</a></li>' for u, n in links) + "</ul></div>" for t, links in FOOT)


def page(title: str, body: str, desc: str = "", root: str = "", on: str = "") -> str:
    nav = "".join(f'<a href="{root}{s["id"]}/index.html" data-s="{s["id"]}"{" class=on" if s["id"] == on else ""}>{esc(s["title"])}</a>'
                  for s in CFG["sections"])
    return f"""<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{esc(title)}</title><meta name="description" content="{esc(desc or CFG['tagline'])}">
{CSP}<link rel="icon" href="data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 32 32'%3E%3Crect width='32' height='32' rx='7' fill='%230b1220'/%3E%3Cpath d='M20 10h-6a5 5 0 000 12h6' stroke='%2310b981' stroke-width='2.6' fill='none'/%3E%3C/svg%3E">
<link rel="stylesheet" href="{root}style.css?v={hashlib.md5((ROOT / 'site' / 'style.css').read_bytes()).hexdigest()[:8]}"></head><body data-s="{on or 'home'}">
<header class="top"><a class="brand" href="{root}index.html"><span class="logo">C<b>X</b></span>{esc(CFG['name'])}</a><nav>{nav}</nav></header>
<main>{body}</main>
<footer class="ff"><div class="fcols">{foot(root)}</div><div class="fend"><div class="sister">Our sites: <a href="https://thethreatwatch.com/">The Threat Watch</a> · <a href="https://exploitwatch.net/">ExploitWatch</a> · <a href="https://aithreatwatch.net/">AI Threat Watch</a> · <a href="https://swissthreatwatch.ch/">Swiss Threat Watch</a> · <a href="https://cyberlabx.ch/">CyberLabX</a> · <a href="https://thethreatwatch.com/child-online-safety/">🛡 Child Online Safety</a></div><div class="fsoc"><a href="https://x.com/TheThreatWatch" rel="noopener me">X @TheThreatWatch</a> <a href="https://www.linkedin.com/company/thethreatwatch/" rel="noopener me">LinkedIn</a> <a href="https://mastodon.social/@thethreatwatch" rel="noopener me">Mastodon</a> <a href="https://bsky.app/profile/thethreatwatch.bsky.social" rel="noopener me">Bluesky</a></div><p>{esc(CFG['name'])} · <a href="mailto:{esc(CFG['contact'])}">{esc(CFG['contact'])}</a> · <a href="{root}privacy.html">Privacy</a></p><p>Commands and scripts are provided as is: test them before using them in production.</p></div></footer>
<script src="{root}site.js"></script>{STATS}</body></html>"""


def toolbox(index: list) -> int:
    """data/toolbox.yaml -> tools/toolbox.html with team/category filters."""
    f = ROOT / "data" / "toolbox.yaml"
    if not f.exists():
        return 0
    d = yaml.safe_load(f.read_text(encoding="utf-8"))
    cats, tools = d["categories"], d["tools"]
    teams = {"blue": "Blue team", "red": "Red team", "purple": "Purple team"}
    btn = lambda grp, val, label: f'<button class="btn f" data-g="{grp}" data-v="{val}">{esc(label)}</button>'
    filt = ('<div class="filters">' + btn("team", "", "All teams") + "".join(btn("team", k, v) for k, v in teams.items()) + "</div>"
            '<div class="filters">' + btn("cat", "", "All categories") + "".join(btn("cat", k, v) for k, v in cats.items()) + "</div>")
    by_cat = {}
    for x in sorted(tools, key=lambda x: x["name"].lower()):
        team = x.get("team", "blue")
        dom = re.sub(r"^https?://(www\.)?([^/]+).*$", r"\2", x["url"])
        by_cat.setdefault(x["cat"], []).append(
            f'<a class="tool" href="{esc(x["url"])}" rel="noopener" target="_blank" data-team="{team}" data-cat="{x["cat"]}">'
            f'<span class="t-top"><b>{esc(x["name"])}</b><span class="team {team}">{teams.get(team, "").split()[0]}</span></span>'
            f'<p>{esc(x["desc"])}</p><span class="t-dom">{esc(dom)} · {esc(x.get("kind", "tool"))}</span></a>')
        index.append({"t": x["name"], "s": "Tools", "d": x["desc"], "u": x["url"]})
    groups = "".join(f'<section class="tgroup" data-cat="{k}"><h2 class="group">{esc(v)} <span class="n">{len(by_cat[k])}</span></h2>'
                     f'<div class="tgrid">{"".join(by_cat[k])}</div></section>' for k, v in cats.items() if k in by_cat)
    body = ('<div class="crumbs"><a href="../index.html">Home</a> / <a href="index.html">Tools</a></div>'
            f'<h1>Toolbox</h1><p class="meta">{len(tools)} tools, services and references for blue, red and purple teams. '
            'Every link goes to the official site or repository. Red team tools: only on systems you own or are explicitly authorised to test.</p>'
            f'<div class="tbar"><input id="tq" class="tq" type="search" placeholder="Filter tools… (name, use, site)"><span id="tcount" class="tcount"></span></div>'
            f'{filt}<div id="tl">{groups}</div>')
    (OUT / "tools" / "toolbox.html").write_text(page(f"Toolbox · {CFG['name']}", body, "Blue, red and purple team toolbox", "../", "tools"), encoding="utf-8")
    index.append({"t": "Toolbox", "s": "Tools", "d": "All tools, filterable by team and category", "u": "tools/toolbox.html"})
    return len(tools)


def recent_additions(days: int = 7) -> list[tuple[str, str]]:
    """(date, path) of pages and scripts added to git in the last `days` days, newest first.
    Nothing older than `new_since` (config.yaml) counts, so the first bulk import is not shown as new."""
    import datetime, subprocess
    first = (datetime.date.today() - datetime.timedelta(days=days - 1)).isoformat()
    first = max(first, str(CFG.get("new_since", "")))
    log = subprocess.run(["git", "log", "--diff-filter=A", "--format=@%cs", "--name-only", "--", "content", "scripts"],
                         cwd=ROOT, capture_output=True, text=True).stdout
    day, out = "", []
    for line in log.splitlines():
        if line.startswith("@"):
            day = line[1:]
        elif line and day >= first:
            out.append((day, line))
    return sorted(out, reverse=True)


def new_info(index: list) -> tuple[dict, str]:
    """Number of new pages per section, and the "New" line with the additions of the latest day."""
    titles = {i["u"]: i["t"] for i in index}
    found = {}
    for day, path in recent_additions():
        p = Path(path)
        if p.parts[0] == "scripts" and p.suffix in LANG:
            sid, url = "scripts", "scripts/" + re.sub(r"[^a-z0-9]+", "-", p.stem.lower()).strip("-") + ".html"
        elif p.parts[0] == "content" and len(p.parts) == 3 and p.suffix == ".md":
            sid, url = p.parts[1], f"{p.parts[1]}/{p.stem}.html"
        else:
            continue
        if url in titles:   # drafts, removed files and non-pages are not listed
            found.setdefault(url, (day, sid))
    if not found:
        return {}, ""
    counts, latest = {}, max(d for d, _ in found.values())
    for d, sid in found.values():
        counts[sid] = counts.get(sid, 0) + 1
    parts = []
    for sec in CFG["sections"]:
        urls = sorted((u for u, v in found.items() if v == (latest, sec["id"])), key=lambda u: titles[u].lower())
        if not urls:
            continue
        if len(urls) <= 2:
            links = ", ".join(f'<a href="{u}">{esc(titles[u])}</a>' for u in urls)
        else:
            links = f'<a href="{sec["id"]}/index.html">{len(urls)} pages</a>'
        parts.append(f'<span class="new-s"><b>{esc(sec["title"])}:</b> {links}</span>')
    line = (f'<section class="news" aria-label="Latest additions"><span class="news-tag">New</span>'
            f'<span class="news-d">{latest[8:10]}.{latest[5:7]}</span>{"".join(parts)}</section>')
    return counts, line


def build() -> None:
    import subprocess, sys
    subprocess.run([sys.executable, str(ROOT / "tools" / "diagrams.py")], check=True)
    subprocess.run([sys.executable, str(ROOT / "tools" / "diagrams_boxes.py")], check=True)
    if OUT.exists():
        shutil.rmtree(OUT)
    shutil.copytree(ROOT / "site", OUT)
    index, planned = [], {}
    plan = yaml.safe_load((ROOT / "content" / "plan.yaml").read_text(encoding="utf-8"))

    for sec in CFG["sections"]:
        sid, items = sec["id"], []
        (OUT / sid).mkdir(parents=True, exist_ok=True)
        files = sorted((ROOT / "content" / sid).glob("*.md")) if (ROOT / "content" / sid).exists() else []
        if sid == "scripts":
            items.extend(script_pages(index))
        for p in files:
            meta, body = read(p)
            if meta.get("draft"):
                continue
            slug = p.stem
            src = "".join(f'<li><a href="{esc(s["url"])}" rel="noopener">{esc(s["title"])}</a></li>'
                          for s in meta.get("sources") or [])
            ver = f'<span class="verified">Verified against the sources below</span>' if meta.get("verified") else ""
            tldr = f'<div class="tldr"><b>TL;DR</b> {esc(meta["tldr"])}</div>' if meta.get("tldr") else ""
            art = (f'<div class="crumbs"><a href="../index.html">Home</a> / <a href="index.html">{esc(sec["title"])}</a></div>'
                   f'<article{" data-path" if meta.get("path") else ""}><h1>{esc(meta.get("title", slug))}</h1>{tldr}{render_md(body)}{attack_line(meta.get("attack") or [])}'
                   f'<div class="sources"><h2 style="border:0">Sources</h2><ul>{src}</ul>{ver}</div>'
                   f'<p class="actions"><button class="btn" type="button" data-png>Save cheat sheet as image (PNG)</button> '
                   f'<button class="btn" type="button" data-print>Print / save as PDF</button></p></article>')
            (OUT / sid / f"{slug}.html").write_text(
                page(f'{meta.get("title", slug)} · {CFG["name"]}', art, meta.get("summary", ""), "../", sid), encoding="utf-8")
            items.append({"slug": slug, "title": meta.get("title", slug), "summary": meta.get("summary", "")})
            index.append({"t": meta.get("title", slug), "s": sec["title"], "d": meta.get("summary", ""),
                          "u": f"{sid}/{slug}.html"})
        done = {i["slug"] for i in items}
        soon = [x for x in plan.get(sid, []) if x["slug"] not in done]
        planned[sid] = len(items)
        if sid == "tools" and (ROOT / "data" / "toolbox.yaml").exists():
            items.insert(0, {"slug": "toolbox", "title": "Toolbox", "summary": "All tools, filterable by blue, red and purple team"})
        def tile(i):
            if i.get("lang"):   # script: file name breaks at hyphens and between words, language tag
                name = re.sub(r"(?<=[a-z])(?=[A-Z])|(?<=-)", "<wbr>", esc(re.sub(r"\.(ps1|sh|sql)$", "", i["title"])))
                return (f'<a class="tile script" href="{i["slug"]}.html"><h3>{name}</h3><p>{esc(i["summary"])}</p>'
                        f'<span class="lang">{esc(i["lang"])}</span></a>')
            return f'<a class="tile" href="{i["slug"]}.html"><h3>{esc(i["title"])}</h3><p>{esc(i["summary"])}</p></a>'

        soon_tile = lambda x: f'<div class="tile soon"><h3>{esc(x["title"])}</h3><p>Coming soon</p></div>'
        grp = GROUPS.get(sid)
        if grp:
            by_slug, used, parts, chips = {i["slug"]: i for i in items}, set(), [], []
            for gname, slugs in grp.items():
                tiles = "".join(tile(by_slug[s]) for s in slugs if s in by_slug)
                used.update(slugs)
                if tiles:
                    gid = "g-" + re.sub(r"[^a-z0-9]+", "-", gname.lower()).strip("-")
                    parts.append(f'<section class="sgroup" id="{gid}"><h2 class="group">{esc(gname)}</h2><div class="tiles">{tiles}</div></section>')
                    chips.append(f'<a class="chip" href="#{gid}">{esc(gname)} <span>{tiles.count("class=\"tile")}</span></a>')
            rest = [i for i in items if i["slug"] not in used]
            if rest:
                parts.append('<h2 class="group">More</h2><div class="tiles">' + "".join(tile(i) for i in rest) + "</div>")
            lst = ('<div class="tbar"><input id="sq" class="tq" type="search" placeholder="Filter this section…"><span id="scount" class="tcount"></span></div>'
                   f'<nav class="chips">{"".join(chips)}</nav>' + "".join(parts))
        else:
            lst = '<div class="tiles">' + "".join(tile(i) for i in items) + "</div>"
        if soon:
            lst += '<h2 class="group">Coming soon</h2><div class="tiles">' + "".join(soon_tile(x) for x in soon) + "</div>"
        body = (f'<div class="crumbs"><a href="../index.html">Home</a></div><h1>{esc(sec["title"])}</h1>'
                f'<p class="meta">{esc(sec["desc"])}</p>{lst}')
        (OUT / sid / "index.html").write_text(page(f'{sec["title"]} · {CFG["name"]}', body, sec["desc"], "../", sid), encoding="utf-8")

    ntools = toolbox(index)
    # Data for the online tools: tables of the ports and event ID pages as JSON
    for src, dst in (("tools/ports.md", "ports.json"), ("harden/event-ids.md", "events.json")):
        rows = []
        for tbl in re.findall(r"((?:^\|.*\|\s*\n)+)", read(ROOT / "content" / src)[1], re.M):
            lines = [l.strip().strip("|").split("|") for l in tbl.strip().splitlines()]
            hdr = [h.strip() for h in lines[0]]
            for cells in lines[2:]:
                cells = [c.strip().replace("**", "").replace("`", "") for c in cells]
                if cells and re.match(r"^\d", cells[0]):
                    rows.append(dict(zip(hdr, cells)))
        (OUT / dst).write_text(json.dumps(rows, ensure_ascii=False), encoding="utf-8")
    privacy = ('<div class="crumbs"><a href="index.html">Home</a></div><article><h1>Privacy and reuse</h1>'
               '<p>This site sets <b>no cookies</b>, shows no advertising and has no user accounts.</p>'
               '<h2>Visit statistics</h2><p>Visits are counted with <a href="https://www.goatcounter.com/help/privacy" rel="noopener">GoatCounter</a>, '
               'without cookies and without storing your IP address: page, referring site, browser, operating system, country, language and screen width.</p>'
               '<p>On the learning paths page, the guides you tick are kept in your own browser only. The page has a button to clear them.</p>'
               '<h2>Online tools</h2><p>The email security checker sends the domain you type to Cloudflare\'s DNS over HTTPS service (cloudflare-dns.com) to read its public DNS records.</p>'
               '<h2>Hosting</h2><p>The site is hosted on GitHub Pages. See the '
               '<a href="https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement" rel="noopener">GitHub General Privacy Statement</a>.</p>'
               '<h2 id="reuse">Using our guides and scripts</h2><p><b>You may use them, at home and at work, companies included, free of charge.</b> You may copy, run and adapt our scripts, commands and guides for your own needs or inside your organisation, '
               'print them, use them in training, and use them in your work for a client. When you share a guide or a script, name CyberLabX and link to https://cyberlabx.ch.</p>'
               '<p><b>Not allowed without written permission:</b> selling them, alone or in a paid product or package, republishing the site or large parts of it, or presenting them as your own.</p>'
               '<p>Third-party content keeps its own licence: rules, tools and documents we link to, product names, and the Archivo and JetBrains Mono fonts (SIL Open Font License 1.1). Scripts and commands are provided as is, without warranty: test them before using them in production.</p>'
               f'<h2>Contact</h2><p><a href="mailto:{esc(CFG["contact"])}">{esc(CFG["contact"])}</a></p></article>')
    (OUT / "privacy.html").write_text(page(f'Privacy · {CFG["name"]}', privacy, "Privacy, visit statistics and how you may use our guides and scripts"), encoding="utf-8")
    log = ('<style>.chg-log h2{margin:30px 0 8px}.chg-log ul{list-style:none;padding:0;margin:0}.chg-log li{display:flex;gap:12px;align-items:baseline;padding:8px 0;border-bottom:1px solid #1e2937}'
           '.chg-log .t{flex:0 0 74px;font-size:11px;font-weight:700;letter-spacing:.04em}.chg-log .new{color:#10b981}.chg-log .chg{color:#58a6ff}.chg-log .fix{color:#d29922}</style>'
           '<div class="crumbs"><a href="index.html">Home</a></div><article class="chg-log"><h1>Changelog</h1>'
           '<p>What we added, changed and fixed on CyberLabX since its first version. Newest version first. '
           '<b class="new">NEW</b> a page or a feature · <b class="chg">CHANGED</b> a change of method or display · <b class="fix">FIXED</b> a correction. '
           'The other sites: <a href="https://thethreatwatch.com/changelog.html">changelog of all our sites</a>.</p>'
           + (ROOT / "content" / "changelog.html").read_text(encoding="utf-8") + "</article>")
    (OUT / "changelog.html").write_text(page(f'Changelog · {CFG["name"]}', log, "What is new, changed and fixed on CyberLabX, version by version"), encoding="utf-8")
    new, news = new_info(index)
    # Home page: the sections are the ports of a patch panel, each with its own cable colour, plugged into the search box
    n, cables, ports = len(CFG["sections"]), [], []
    for k, sec in enumerate(CFG["sections"]):
        sid, x = sec["id"], round((k + .5) * 1200 / n, 1)
        off = k - (n - 1) / 2
        top, mid = round(600 + off * 62, 1), round(38 + (n / 2 - abs(off)) * 17)   # outer cables turn higher, so that none cross
        cables.append(f'<path data-s="{sid}" d="M{top},0 C{top},{mid} {top},{mid} {round((top + x) / 2, 1)},{mid} S{x},{mid} {x},128"/>')
        fresh = f' <em>{new[sid]} new</em>' if new.get(sid) else ""
        ports.append(f'<a class="port" data-s="{sid}" href="{sid}/index.html"><i class="jack" aria-hidden="true"></i><span class="pt"><b>{esc(sec["title"])}</b>'
                     f'<span class="pd">{esc(sec["desc"])}</span><span class="pn">{planned[sid]} pages{fresh}</span></span></a>')
    panel = (f'<svg class="cables" viewBox="0 0 1200 128" preserveAspectRatio="none" aria-hidden="true">{"".join(cables)}</svg>'
             f'<nav class="panel" aria-label="Sections">{"".join(ports)}</nav>')
    home = (f'<section class="hero"><h1>Cyber<span>LabX</span></h1><p>{esc(CFG["tagline"])}</p>'
            f'<div class="search"><input id="q" type="search" aria-label="Search the site" placeholder="Search: port 445, mailbox, DNS, ssh…" autocomplete="off">'
            f'<div class="results" id="res"></div></div></section>{panel}{news}{kev_band()}{FIVE}')
    (OUT / "index.html").write_text(page(f'{CFG["name"]} · IT and security reference', home), encoding="utf-8")
    (OUT / "search.json").write_text(json.dumps(index, ensure_ascii=False), encoding="utf-8")
    pages = sorted(p.relative_to(OUT).as_posix() for p in OUT.rglob("*.html") if p.name not in ("404.html", "construction.html"))
    address = lambda p: f"{CFG['url'].rstrip('/')}/{re.sub(r'(^|/)index[.]html$', r'\1', p)}"
    for p in pages:   # official address of each page for search engines, the same as in the sitemap
        f = OUT / p
        h = f.read_text(encoding="utf-8")
        if 'rel="canonical"' not in h:
            f.write_text(h.replace("</title>", f'</title><link rel="canonical" href="{esc(address(p))}">', 1), encoding="utf-8")
    locs = "".join(f"<url><loc>{esc(address(p))}</loc></url>\n" for p in pages)
    (OUT / "sitemap.xml").write_text('<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
                                     + locs + "</urlset>\n", encoding="utf-8")
    print(f"Built {len(index)} page(s), sitemap: {len(pages)} URLs")

    if CFG.get("construction"):
        # Public site = "Under construction" page only. Full site kept in _preview/ for review.
        prev = ROOT / "_preview"
        if prev.exists():
            shutil.rmtree(prev)
        OUT.rename(prev)
        OUT.mkdir()
        for f in ("style.css", "CNAME"):
            if (ROOT / "site" / f).exists():
                shutil.copy(ROOT / "site" / f, OUT / f)
        shutil.copy(ROOT / "site" / "construction.html", OUT / "index.html")
        print("Construction mode: _site = under construction page, full site in _preview/")


if __name__ == "__main__":
    build()
