"""Draw the simple box-and-arrow diagrams of the site as SVG, in the site's colours.

Usage: python3 tools/diagram.py   (writes every diagram defined in DIAGRAMS to site/img/)

A diagram is: title, width, height, boxes {id: (x, y, w, h, label, sublabel, colour)},
arrows [(from_id, to_id, label, style)] where style is "solid" or "dash".
"""
from pathlib import Path
from html import escape

SANS = "Inter, system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif"
MONO = "'JetBrains Mono', ui-monospace, Consolas, monospace"
COL = {"g": "#10b981", "b": "#60a5fa", "o": "#f59e0b", "r": "#f87171", "p": "#a78bfa", "s": "#94a3b8"}
OUT = Path(__file__).resolve().parent.parent / "site" / "img"


def edge(b, tx, ty):
    """Point on the border of box b in the direction of (tx, ty)."""
    x, y, w, h = b[:4]
    cx, cy = x + w / 2, y + h / 2
    dx, dy = tx - cx, ty - cy
    if dx == 0 and dy == 0:
        return cx, cy
    sx = (w / 2) / abs(dx) if dx else 1e9
    sy = (h / 2) / abs(dy) if dy else 1e9
    s = min(sx, sy)
    return cx + dx * s, cy + dy * s


def svg(title, W, H, boxes, arrows, note=""):
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" role="img" aria-label="{escape(title)}"><title>{escape(title)}</title><defs>']
    for k, c in COL.items():
        o.append(f'<marker id="m{k}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" fill="{c}"/></marker>')
    o.append(f'</defs><rect width="{W}" height="{H}" rx="14" fill="#111a2e" stroke="#1f2b45"/>')
    o.append(f'<text x="24" y="34" font-family="{SANS}" font-size="17" font-weight="700" fill="#e5e9f0">{escape(title)}</text>')
    for a in arrows:
        f, t, label = a[0], a[1], a[2]
        style = a[3] if len(a) > 3 else "solid"
        ck = a[4] if len(a) > 4 else "g"
        bf, bt = boxes[f], boxes[t]
        cf = (bf[0] + bf[2] / 2, bf[1] + bf[3] / 2)
        ct = (bt[0] + bt[2] / 2, bt[1] + bt[3] / 2)
        x1, y1 = edge(bf, *ct)
        x2, y2 = edge(bt, *cf)
        dash = ' stroke-dasharray="5 5"' if style == "dash" else ""
        o.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{COL[ck]}" stroke-width="1.8"{dash} marker-end="url(#m{ck})"/>')
        if label:
            mx, my = (x1 + x2) / 2, (y1 + y2) / 2
            tw = 6.3 * len(label) + 12
            length = ((x2 - x1) ** 2 + (y2 - y1) ** 2) ** 0.5
            horizontal = abs(x2 - x1) >= abs(y2 - y1)
            if length < tw + 24:
                # short arrow: label beside the line, so it never hides it
                if horizontal:
                    o.append(f'<text x="{mx:.1f}" y="{my - 8:.1f}" text-anchor="middle" font-family="{MONO}" font-size="10.5" fill="#cbd5e1">{escape(label)}</text>')
                else:
                    o.append(f'<text x="{mx + 8:.1f}" y="{my + 4:.1f}" font-family="{MONO}" font-size="10.5" fill="#cbd5e1">{escape(label)}</text>')
            else:
                o.append(f'<rect x="{mx - tw / 2:.1f}" y="{my - 10:.1f}" width="{tw:.1f}" height="18" rx="4" fill="#111a2e"/>')
                o.append(f'<text x="{mx:.1f}" y="{my + 3:.1f}" text-anchor="middle" font-family="{MONO}" font-size="10.5" fill="#cbd5e1">{escape(label)}</text>')
    for k, (x, y, w, h, label, sub, c) in boxes.items():
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="9" fill="#0b1220" stroke="{COL[c]}" stroke-width="1.5"/>')
        big = len(label) == 1          # a single digit or letter: show it large
        fs = 30 if big else 13.5
        ty = y + h / 2 + ((4 if big else -3) if sub else 5)
        o.append(f'<text x="{x + w / 2}" y="{ty}" text-anchor="middle" font-family="{SANS}" font-size="{fs}" font-weight="700" fill="{COL[c] if big else "#e5e9f0"}">{escape(label)}</text>')
        if sub:
            o.append(f'<text x="{x + w / 2}" y="{ty + (22 if big else 16)}" text-anchor="middle" font-family="{MONO}" font-size="10.5" fill="#94a3b8">{escape(sub)}</text>')
    if note:
        o.append(f'<text x="24" y="{H - 16}" font-family="{SANS}" font-size="12" fill="#94a3b8">{escape(note)}</text>')
    o.append("</svg>")
    return "".join(o)
