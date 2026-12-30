"""Makes one print-quality PDF per guide: _site/pdf/<section>-<slug>.pdf, and adds the "Download PDF" button.

Run after build.py: python tools/make_pdf.py _site [--only learn/dns,harden/smb-hardening]
Needs playwright and Chrome. A guide whose PDF fails simply keeps its page without the button.
"""
import argparse
import base64
import functools
import html
import http.server
import re
import sys
import threading
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SECTIONS = ("learn", "commands", "troubleshoot", "harden", "training")
URL = "https://cyberlabx.ch"
# Dark diagram colours -> light ones, for paper
LIGHT = {"#0b1220": "#ffffff", "#111a2e": "#f6f8fb", "#1f2b45": "#d5dce6", "#e5e9f0": "#0f172a", "#cbd5e1": "#334155",
         "#94a3b8": "#526075", "#34d399": "#047857", "#10b981": "#059669", "#60a5fa": "#2563eb", "#f59e0b": "#b45309",
         "#f87171": "#dc2626", "#ef4444": "#dc2626", "#a78bfa": "#7c3aed"}


def fonts() -> str:
    out = ""
    for family, stem, weights in (("Inter", "inter", (400, 600, 700)), ("JetBrains Mono", "jetbrains-mono", (400, 600))):
        for w in weights:
            data = base64.b64encode((ROOT / "tools" / "fonts" / f"{stem}-latin-{w}-normal.woff2").read_bytes()).decode()
            out += f'@font-face{{font-family:"{family}";font-weight:{w};src:url(data:font/woff2;base64,{data}) format("woff2")}}'
    return out


CSS = """
:root{--bg:#fff;--card:#f6f8fb;--card2:#eaf0f6;--line:#d5dce6;--text:#0f172a;--muted:#475569;--accent:#059669;--accent2:#047857;
 --run:#059669;--extract:#2563eb;--warn:#d97706;--danger:#dc2626}
*{-webkit-print-color-adjust:exact;print-color-adjust:exact}
html,body{background:#fff}
body{font-size:10.5pt;line-height:1.5;color:var(--text)}
.top,footer,.crumbs,.actions,.dl,.copy,.btn{display:none!important}
main{max-width:none;padding:0;margin:0}
.pdfhead{background:#0b1220;color:#e5e9f0;border-radius:10px;padding:20px 24px 18px;margin:0 0 14px;border-bottom:4px solid #10b981}
.pdfhead .b{display:flex;justify-content:space-between;align-items:center;font-size:9pt;color:#a7b4c7}
.pdfhead .b b{font-size:12pt;color:#fff}.pdfhead .b b i{font-style:normal;color:#34d399}
.pdfhead h1,.pdfhead p{text-align:left;max-width:none}
.pdfhead h1{font-size:23pt;line-height:1.18;margin:16px 0 8px;color:#fff;letter-spacing:-.01em}
.pdfhead p{margin:0;font-size:10pt;color:#cbd5e1}
.pdfhead .m{margin-top:12px;font:8.5pt "JetBrains Mono",monospace;color:#34d399}
article>h1{display:none}
article h2{font-size:14.5pt;margin:20px 0 6px;padding-top:0;border-top:0;color:#0b1220;break-after:avoid}
article h2::before{content:"";display:inline-block;width:4px;height:.85em;background:#10b981;border-radius:2px;margin-right:8px;vertical-align:-1px}
article h3{font-size:11.5pt;margin:14px 0 4px;break-after:avoid}
p,li{orphans:3;widows:3}
a{color:#047857;overflow-wrap:anywhere}
table{font-size:9.3pt;margin:10px 0}th,td{padding:5px 8px;overflow-wrap:break-word}
tr,.card,.callout,.tldr,article img{break-inside:avoid}thead{display:table-header-group}
th{color:#0b1220}
code{overflow-wrap:anywhere}
.cards{display:grid;grid-template-columns:1fr 1fr;gap:10px}.card{padding:10px 12px}.card h3{font-size:11pt;margin:0 0 6px}
.card h3 .num,.tag{color:#fff}.row{font-size:9pt;padding:4px 0;flex-direction:column;gap:0}.row code{overflow-wrap:anywhere}.row span{text-align:left}
.code{background:#f6f8fb;break-inside:auto}.code .bar{padding:4px 10px;font-size:8.5pt;break-after:avoid}
.code pre{white-space:pre-wrap;overflow-wrap:anywhere;font-size:8.6pt;line-height:1.45;padding:9px 12px}
.fig{margin:12px 0;break-inside:avoid;text-align:center}.fig svg{max-width:100%;height:auto}
.sources{font-size:8.8pt;break-inside:auto}.sources h2{margin-top:8px}.sources h2::before{display:none}
.sources li{break-inside:avoid}.sources a::after{content:" " attr(href);color:#526075;font-size:7.8pt}
.pdfnote{margin-top:14px;font-size:8.3pt;color:#526075;border-top:1px solid #d5dce6;padding-top:8px}
"""

PREPARE = """async ([css, section, url, base]) => {
  const st = document.createElement('style'); st.textContent = css; document.head.appendChild(st);
  const art = document.querySelector('article'), h1 = art.querySelector('h1');
  const desc = document.querySelector('meta[name=description]').content;
  const ver = (art.querySelector('.verified') || {}).textContent || '';
  const el = (t, c, x) => { const e = document.createElement(t); if (c) e.className = c; if (x) e.textContent = x; return e; };
  const head = el('div', 'pdfhead'), bar = el('div', 'b'), brand = el('b');
  brand.append('Cyber', el('i', '', 'LabX')); bar.append(brand, el('span', '', section));
  head.append(bar, el('h1', '', h1.textContent), el('p', '', desc), el('div', 'm', [ver, url.replace('https://', '')].filter(Boolean).join('  |  ')));
  art.prepend(head);
  art.append(el('div', 'pdfnote', 'CyberLabX, IT and security reference. Commands and scripts are provided as is: test them before using them in production. The online page may be newer than this copy: ' + url));
  // links must work from the downloaded file
  document.querySelectorAll('article a[href]').forEach(a => { const h = a.getAttribute('href');
    if (!/^(https?:|mailto:|#)/.test(h)) a.setAttribute('href', new URL(h, base).href); });
  // diagrams go inline, so that they use the embedded fonts
  for (const i of art.querySelectorAll('img[src$=".svg"]')) {
    const d = el('div', 'fig'); d.innerHTML = await (await fetch(i.src)).text(); i.replaceWith(d); }
  art.querySelectorAll('details').forEach(d => { d.open = true; });
  art.querySelectorAll('table').forEach(t => { if (t.rows.length <= 9) t.style.breakInside = 'avoid'; });
  await document.fonts.ready;
  return h1.textContent;
}"""

FOOT = ('<div style="width:100%;font:7.5pt Inter,Arial,sans-serif;color:#64748b;padding:0 15mm;display:flex;justify-content:space-between">'
        '<span>CyberLabX &middot; __T__</span><span>cyberlabx.ch &middot; <span class="pageNumber"></span> / <span class="totalPages"></span></span></div>')


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a):
        pass


def light_svg(site: Path, route) -> None:
    f = site / "img" / route.request.url.split("/")[-1].split("?")[0]
    if not f.is_file():
        return route.abort()
    text = re.sub("|".join(LIGHT), lambda m: LIGHT[m.group(0)], f.read_text(encoding="utf-8"))
    route.fulfill(body=text, content_type="image/svg+xml")


def button(page: Path, name: str, size: int) -> None:
    s = page.read_text(encoding="utf-8")
    link = f'href="../pdf/{name}" download>Download PDF <small>{max(1, round(size / 1024))} KB</small></a>'
    s = re.sub(r'(<article><h1>.*?</h1>)', lambda m: m.group(1) + f'<p class="dl"><a class="btn main" {link}</p>', s, count=1, flags=re.S)
    s = s.replace('<button class="btn" type="button" onclick="window.print()">Print / save as PDF</button>', f'<a class="btn" {link}', 1)
    page.write_text(s, encoding="utf-8")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("site")
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    from playwright.sync_api import sync_playwright
    site = Path(a.site).resolve()
    only = {x for x in a.only.split(",") if x}
    todo = [(s, p) for s in SECTIONS for p in sorted((site / s).glob("*.html"))
            if p.name != "index.html" and (not only or f"{s}/{p.stem}" in only)]
    (site / "pdf").mkdir(exist_ok=True)
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=str(site)))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    css = fonts() + CSS
    names = {"learn": "Learn", "commands": "Commands", "troubleshoot": "Troubleshoot", "harden": "Security", "training": "Training"}
    ok, bad = 0, []
    with sync_playwright() as p:
        b = p.chromium.launch(channel="chrome")
        pg = b.new_page(viewport={"width": 1000, "height": 1200})
        pg.route("**/*", lambda r: r.continue_() if r.request.url.startswith(("http://127.0.0.1", "data:")) else r.abort())
        pg.route("**/img/*.svg*", lambda r: light_svg(site, r))
        pg.emulate_media(media="print")
        for sec, f in todo:
            rel, name = f"{sec}/{f.name}", f"cyberlabx-{f.stem}.pdf"
            out = site / "pdf" / name
            try:
                if out.exists():
                    raise ValueError("two guides share this name")
                pg.goto(f"http://127.0.0.1:{srv.server_port}/{rel}", wait_until="load", timeout=30000)
                title = pg.evaluate(PREPARE, [css, names[sec], f"{URL}/{rel}", f"{URL}/{rel}"])
                pg.pdf(path=str(out), format="A4", print_background=True, tagged=True, outline=True, display_header_footer=True,
                       header_template="<span></span>", footer_template=FOOT.replace("__T__", html.escape(title)),
                       margin={"top": "13mm", "bottom": "16mm", "left": "15mm", "right": "15mm"})
                button(f, name, out.stat().st_size)
                ok += 1
            except Exception as e:  # noqa: BLE001
                bad.append(f"{rel}: {type(e).__name__} {str(e)[:120]}")
        b.close()
    srv.shutdown()
    print(f"{ok} PDF(s) made, {sum(x.stat().st_size for x in (site / 'pdf').glob('*.pdf')) // 1024} KB")
    for x in bad:
        print(f"::warning title=PDF::{x}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
