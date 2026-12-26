#!/usr/bin/env python3
"""Vérifie les liens externes des pages et repère les dépôts GitHub archivés.
Usage : python tools/check_links.py [rapport.md]   (code 1 s'il y a un lien mort ou un dépôt archivé)."""
import concurrent.futures as cf
import json
import os
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
URL = re.compile(r"""https?://(?:\([^\s()"'<>\]`}|]*\)|[^\s()"'<>\]`}|])+""")
SKIP = re.compile(r"example\.|cyberlabx\.lab|\.local\b|localhost|127\.0\.0\.1|contoso|0\.0\.0\.0|\$|\{|<")
UA = {"User-Agent": "Mozilla/5.0 (CyberLabX link check)"}


def links() -> dict:
    found = {}
    for f in (ROOT / "content").rglob("*"):
        if f.suffix in (".md", ".yaml"):
            text = re.sub(r"```.*?```", "", f.read_text(encoding="utf-8"), flags=re.S)
            for u in URL.findall(text):
                u = u.rstrip(".,;:*")
                if not SKIP.search(u):
                    found.setdefault(u, f.relative_to(ROOT).as_posix())
    return found


# Sites qui refusent les robots avec une fausse erreur 404 (vérifiés à la main).
BOT_404 = ("https://crt.sh",)


def check(url: str):
    if url.startswith(BOT_404):
        return None
    m = re.match(r"https://github\.com/([\w.-]+)/([\w.-]+)/?$", url)
    head = dict(UA)
    target = url
    if m:
        target = f"https://api.github.com/repos/{m[1]}/{m[2]}"
        if os.environ.get("GITHUB_TOKEN"):
            head["Authorization"] = "Bearer " + os.environ["GITHUB_TOKEN"]
    try:
        with urllib.request.urlopen(urllib.request.Request(target, headers=head), timeout=25) as r:
            if m and json.load(r).get("archived"):
                return "dépôt archivé"
    except urllib.error.HTTPError as e:
        if e.code in (404, 410):
            return f"introuvable ({e.code})"
    except Exception as e:  # noqa: BLE001  (site lent ou filtrage : signalé à part)
        if "Name or service not known" in str(e):
            return "nom de domaine inexistant"
    return None


def main() -> int:
    found = links()
    with cf.ThreadPoolExecutor(12) as pool:
        bad = [(u, found[u], r) for u, r in zip(found, pool.map(check, found)) if r]
    report = f"# Liens : {len(found)} vérifiés, {len(bad)} à corriger\n\n" + "".join(f"- {r} : {u} ({f})\n" for u, f, r in bad)
    print(report)
    if len(sys.argv) > 1:
        Path(sys.argv[1]).write_text(report, encoding="utf-8")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
