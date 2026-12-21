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
LABELS = {"run": "Run", "extract": "Script extract", "danger": "Danger"}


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


def render_md(body: str) -> str:
    body = re.sub(r"```(\w+)[ \t]+(run|extract|danger)\n(.*?)```", code_block, body, flags=re.S)
    body = re.sub(r"^:::cards\n(.*?)^:::$", cards_block, body, flags=re.S | re.M)
    return markdown.markdown(body, extensions=["tables", "toc", "fenced_code"])


def read(p: Path) -> tuple[dict, str]:
    raw = p.read_text(encoding="utf-8")
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", raw, re.S)
    return (yaml.safe_load(m.group(1)) or {}, m.group(2)) if m else ({}, raw)


def page(title: str, body: str, desc: str = "", root: str = "", on: str = "") -> str:
    nav = "".join(f'<a href="{root}{s["id"]}/index.html"{" class=on" if s["id"] == on else ""}>{esc(s["title"])}</a>'
                  for s in CFG["sections"])
    return f"""<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{esc(title)}</title><meta name="description" content="{esc(desc or CFG['tagline'])}">
<link rel="icon" href="data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 32 32'%3E%3Crect width='32' height='32' rx='7' fill='%230b1220'/%3E%3Cpath d='M20 10h-6a5 5 0 000 12h6' stroke='%2310b981' stroke-width='2.6' fill='none'/%3E%3C/svg%3E">
<link rel="stylesheet" href="{root}style.css"></head><body>
<header class="top"><a class="brand" href="{root}index.html"><span class="logo">C<b>X</b></span>{esc(CFG['name'])}</a><nav>{nav}</nav></header>
<main>{body}</main>
<footer>{esc(CFG['name'])} · Commands and scripts are provided as is: test them before using them in production. · <a href="mailto:{esc(CFG['contact'])}">{esc(CFG['contact'])}</a></footer>
<script src="{root}site.js"></script></body></html>"""


def build() -> None:
    if OUT.exists():
        shutil.rmtree(OUT)
    shutil.copytree(ROOT / "site", OUT)
    index, planned = [], {}
    plan = yaml.safe_load((ROOT / "content" / "plan.yaml").read_text(encoding="utf-8"))

    for sec in CFG["sections"]:
        sid, items = sec["id"], []
        (OUT / sid).mkdir(parents=True, exist_ok=True)
        files = sorted((ROOT / "content" / sid).glob("*.md")) if (ROOT / "content" / sid).exists() else []
        for p in files:
            meta, body = read(p)
            if meta.get("draft"):
                continue
            slug = p.stem
            src = "".join(f'<li><a href="{esc(s["url"])}" rel="noopener">{esc(s["title"])}</a></li>'
                          for s in meta.get("sources") or [])
            ver = f'<span class="verified">Verified on {esc(str(meta["verified"]))}</span>' if meta.get("verified") else ""
            tldr = f'<div class="tldr"><b>TL;DR</b> {esc(meta["tldr"])}</div>' if meta.get("tldr") else ""
            art = (f'<div class="crumbs"><a href="../index.html">Home</a> / <a href="index.html">{esc(sec["title"])}</a></div>'
                   f'<article><h1>{esc(meta.get("title", slug))}</h1>{tldr}{render_md(body)}'
                   f'<div class="sources"><h2 style="border:0">Sources</h2><ul>{src}</ul>{ver}</div>'
                   f'<p><button class="btn" onclick="window.print()">Download cheat sheet (PDF)</button></p></article>')
            (OUT / sid / f"{slug}.html").write_text(
                page(f'{meta.get("title", slug)} · {CFG["name"]}', art, meta.get("summary", ""), "../", sid), encoding="utf-8")
            items.append({"slug": slug, "title": meta.get("title", slug), "summary": meta.get("summary", "")})
            index.append({"t": meta.get("title", slug), "s": sec["title"], "d": meta.get("summary", ""),
                          "u": f"{sid}/{slug}.html"})
        done = {i["slug"] for i in items}
        soon = [x for x in plan.get(sid, []) if x["slug"] not in done]
        planned[sid] = len(items)
        lst = "".join(f'<a class="item" href="{i["slug"]}.html"><b>{esc(i["title"])}</b><p>{esc(i["summary"])}</p></a>' for i in items)
        lst += "".join(f'<div class="item soon"><b>{esc(x["title"])}</b><p>Coming soon</p></div>' for x in soon)
        body = (f'<div class="crumbs"><a href="../index.html">Home</a></div><h1>{esc(sec["title"])}</h1>'
                f'<p class="meta">{esc(sec["desc"])}</p><div class="list">{lst}</div>')
        (OUT / sid / "index.html").write_text(page(f'{sec["title"]} · {CFG["name"]}', body, sec["desc"], "../", sid), encoding="utf-8")

    tiles = "".join(f'<a class="tile" href="{s["id"]}/index.html"><h3>{esc(s["title"])}</h3><p>{esc(s["desc"])}</p>'
                    f'<div class="n">{planned[s["id"]]} page(s)</div></a>' for s in CFG["sections"])
    home = (f'<section class="hero"><h1>Cyber<span>LabX</span></h1><p>{esc(CFG["tagline"])}</p>'
            f'<div class="search"><input id="q" type="search" placeholder="Search: port 445, mailbox, DNS, ssh…" autocomplete="off">'
            f'<div class="results" id="res"></div></div></section><div class="tiles">{tiles}</div>')
    (OUT / "index.html").write_text(page(f'{CFG["name"]} · IT and security reference', home), encoding="utf-8")
    (OUT / "search.json").write_text(json.dumps(index, ensure_ascii=False), encoding="utf-8")
    print(f"Built {len(index)} page(s)")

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
