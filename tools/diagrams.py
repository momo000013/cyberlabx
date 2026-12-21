"""Generates the site's own diagrams (SVG) in the CyberLabX style: site/img/*.svg.

Two kinds:
  seq  - sequence diagram: actors across the top, numbered messages going down
  flow - boxes left to right (or top to bottom) joined by arrows

Run: python tools/diagrams.py   (build.py calls it too)
"""
from html import escape as esc
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "site" / "img"
BG, CARD, LINE, TEXT, MUTED = "#0b1220", "#111a2e", "#1f2b45", "#e5e9f0", "#94a3b8"
ACC, ACC2, BLUE, AMBER, RED = "#10b981", "#34d399", "#60a5fa", "#f59e0b", "#ef4444"
FONT = "Inter, system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif"
MONO = "'JetBrains Mono', ui-monospace, Consolas, monospace"


def _svg(w, h, body, title):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" role="img" aria-label="{esc(title)}">'
            f'<title>{esc(title)}</title>'
            f'<defs><marker id="a" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">'
            f'<path d="M0,0 L10,5 L0,10 z" fill="{ACC2}"/></marker>'
            f'<marker id="b" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">'
            f'<path d="M0,0 L10,5 L0,10 z" fill="{BLUE}"/></marker></defs>'
            f'<rect width="{w}" height="{h}" rx="14" fill="{CARD}" stroke="{LINE}"/>{body}'
            f'<text x="{w-14}" y="{h-10}" text-anchor="end" font-family="{MONO}" font-size="10" fill="{MUTED}">cyberlabx.ch</text></svg>')


def seq(name, title, actors, msgs, width=None):
    """actors: [label or (label, sub)]; msgs: (from, to, label[, 'reply'|'note'])."""
    n = len(actors)
    w = width or max(640, 190 * n)
    m = 125                                   # side margin: half an actor box + room for step numbers
    gap = (w - 2 * m) / (n - 1) if n > 1 else 0
    xs = [m + i * gap for i in range(n)]
    top, step = 96, 46
    h = top + 30 + step * len(msgs) + 30
    b = [f'<text x="24" y="34" font-family="{FONT}" font-size="17" font-weight="700" fill="{TEXT}">{esc(title)}</text>']
    for x, a in zip(xs, actors):
        lab, sub = (a if isinstance(a, tuple) else (a, ""))
        bw = 150
        b.append(f'<rect x="{x-bw/2}" y="50" width="{bw}" height="{34 if not sub else 40}" rx="8" fill="{BG}" stroke="{ACC}"/>')
        b.append(f'<text x="{x}" y="{70 if not sub else 66}" text-anchor="middle" font-family="{FONT}" font-size="13" font-weight="600" fill="{TEXT}">{esc(lab)}</text>')
        if sub:
            b.append(f'<text x="{x}" y="82" text-anchor="middle" font-family="{MONO}" font-size="10" fill="{MUTED}">{esc(sub)}</text>')
        b.append(f'<line x1="{x}" y1="{92}" x2="{x}" y2="{h-28}" stroke="{LINE}" stroke-dasharray="4 5"/>')
    for i, m in enumerate(msgs):
        f, t, lab = m[0], m[1], m[2]
        kind = m[3] if len(m) > 3 else ""
        y = top + 26 + i * step
        x1, x2 = xs[f], xs[t]
        col, mk = (BLUE, "b") if kind == "reply" else (ACC2, "a")
        b.append(f'<text x="22" y="{y+4}" font-family="{MONO}" font-size="11" fill="{MUTED}">{i+1:02d}</text>')
        if f == t:  # self note
            nw = max(140, 7 * len(lab) + 24)
            b.append(f'<rect x="{x1-nw/2}" y="{y-16}" width="{nw}" height="24" rx="6" fill="{BG}" stroke="{AMBER}"/>')
            b.append(f'<text x="{x1}" y="{y}" text-anchor="middle" font-family="{FONT}" font-size="11" fill="{AMBER}">{esc(lab)}</text>')
            continue
        dash = ' stroke-dasharray="6 4"' if kind == "reply" else ""
        b.append(f'<line x1="{x1}" y1="{y}" x2="{x2 + (-4 if x2 > x1 else 4)}" y2="{y}" stroke="{col}" stroke-width="1.8"{dash} marker-end="url(#{mk})"/>')
        b.append(f'<text x="{(x1+x2)/2}" y="{y-7}" text-anchor="middle" font-family="{MONO}" font-size="11.5" fill="{TEXT}">{esc(lab)}</text>')
    (OUT / f"{name}.svg").write_text(_svg(w, h, "".join(b), title), encoding="utf-8")


def flow(name, title, steps, vertical=False, notes=None):
    """steps: [(label, sub)]; notes: optional text under the diagram."""
    n = len(steps)
    if vertical:
        bw, bh, gap = 520, 46, 22
        w, h = bw + 80, 70 + n * (bh + gap) + (30 if notes else 10)
    else:
        bw, bh, gap = 150, 64, 34
        w, h = max(640, 40 + n * (bw + gap) - gap + 40), 150 + (30 if notes else 0)
    b = [f'<text x="24" y="34" font-family="{FONT}" font-size="17" font-weight="700" fill="{TEXT}">{esc(title)}</text>']
    for i, (lab, sub) in enumerate(steps):
        if vertical:
            x, y = 40, 56 + i * (bh + gap)
        else:
            x, y = 40 + i * (bw + gap), 56
        b.append(f'<rect x="{x}" y="{y}" width="{bw}" height="{bh}" rx="9" fill="{BG}" stroke="{ACC}"/>')
        b.append(f'<text x="{x+12}" y="{y+18}" font-family="{MONO}" font-size="10" fill="{ACC2}">{i+1:02d}</text>')
        cx = x + bw / 2
        b.append(f'<text x="{cx}" y="{y + (bh/2 - 2 if sub else bh/2 + 5)}" text-anchor="middle" font-family="{FONT}" font-size="13" font-weight="600" fill="{TEXT}">{esc(lab)}</text>')
        if sub:
            b.append(f'<text x="{cx}" y="{y + bh/2 + 14}" text-anchor="middle" font-family="{MONO}" font-size="10" fill="{MUTED}">{esc(sub)}</text>')
        if i < n - 1:
            if vertical:
                b.append(f'<line x1="{cx}" y1="{y+bh}" x2="{cx}" y2="{y+bh+gap-3}" stroke="{ACC2}" stroke-width="1.8" marker-end="url(#a)"/>')
            else:
                b.append(f'<line x1="{x+bw}" y1="{y+bh/2}" x2="{x+bw+gap-3}" y2="{y+bh/2}" stroke="{ACC2}" stroke-width="1.8" marker-end="url(#a)"/>')
    if notes:
        b.append(f'<text x="24" y="{h-18}" font-family="{FONT}" font-size="12" fill="{MUTED}">{esc(notes)}</text>')
    (OUT / f"{name}.svg").write_text(_svg(w, h, "".join(b), title), encoding="utf-8")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    seq("tcp-handshake", "TCP three-way handshake", [("Client", "CLX-WS01"), ("Server", "CLX-SRV01:443")], [
        (0, 1, "SYN  seq=x"), (1, 0, "SYN-ACK  seq=y ack=x+1", "reply"), (0, 1, "ACK  ack=y+1"),
        (0, 1, "data (HTTPS)"), (1, 0, "data", "reply"), (0, 1, "FIN"), (1, 0, "FIN-ACK", "reply")])
    seq("dhcp-dora", "DHCP: Discover, Offer, Request, Ack", [("Client", "no IP yet"), ("Relay", "ip helper-address"), ("DHCP server", "CLX-DHCP01")], [
        (0, 1, "DISCOVER (broadcast)"), (1, 2, "DISCOVER (unicast)"), (2, 1, "OFFER 10.10.20.50", "reply"), (1, 0, "OFFER", "reply"),
        (0, 1, "REQUEST 10.10.20.50"), (1, 2, "REQUEST"), (2, 1, "ACK + lease, gateway, DNS", "reply"), (1, 0, "ACK", "reply")], width=760)
    seq("dns-resolution", "DNS resolution of www.example.com", [("Client", "stub resolver"), ("Resolver", "your DNS server"), ("Root", "."), ("TLD", ".com"), ("Authoritative", "example.com")], [
        (0, 1, "A? www.example.com"), (1, 1, "cache miss"), (1, 2, "A? www.example.com"), (2, 1, "ask .com servers", "reply"),
        (1, 3, "A? www.example.com"), (3, 1, "ask example.com NS", "reply"), (1, 4, "A? www.example.com"),
        (4, 1, "A 192.0.2.10  TTL 3600", "reply"), (1, 0, "A 192.0.2.10 (cached)", "reply")], width=1080)
    seq("kerberos", "Kerberos: TGT, service ticket, access", [("Client", "clx.user"), ("KDC", "domain controller"), ("Service", "cifs/CLX-SRV01")], [
        (0, 1, "AS-REQ  (pre-auth timestamp)"), (1, 0, "AS-REP  TGT", "reply"), (0, 1, "TGS-REQ  TGT + cifs/CLX-SRV01"),
        (1, 0, "TGS-REP  service ticket", "reply"), (0, 2, "AP-REQ  service ticket"), (2, 2, "decrypt with own key"), (2, 0, "access granted", "reply")], width=860)
    seq("mail-flow", "Email from sender to recipient", [("Sender", "Outlook / MUA"), ("Sending server", "MSA / MTA"), ("DNS", "MX lookup"), ("Receiving server", "MX"), ("Mailbox", "recipient")], [
        (0, 1, "submit :587 (auth, TLS)"), (1, 2, "MX? cyberlabx.lab"), (2, 1, "10 mx1.cyberlabx.lab", "reply"), (1, 3, "SMTP :25  STARTTLS"),
        (3, 3, "SPF / DKIM / DMARC"), (3, 1, "250 OK", "reply"), (3, 4, "deliver"), (4, 4, "IMAP / MAPI / webmail")], width=1080)
    seq("nat-pat", "PAT: many inside hosts, one public IP", [("PC", "10.10.20.15:51000"), ("Router", "PAT"), ("Web server", "203.0.113.80:443")], [
        (0, 1, "src 10.10.20.15:51000"), (1, 1, "map → 198.51.100.10:62001"), (1, 2, "src 198.51.100.10:62001"),
        (2, 1, "dst 198.51.100.10:62001", "reply"), (1, 1, "look up table"), (1, 0, "dst 10.10.20.15:51000", "reply")], width=760)
    seq("saml-sso", "SAML single sign-on", [("Browser", "user"), ("Application", "service provider"), ("IdP", "Entra ID / AD FS")], [
        (0, 1, "open app"), (1, 0, "redirect + AuthnRequest", "reply"), (0, 2, "AuthnRequest"), (2, 2, "password + MFA"),
        (2, 0, "signed assertion", "reply"), (0, 1, "POST assertion"), (1, 1, "check signature"), (1, 0, "session opened", "reply")], width=760)
    seq("tls13", "TLS 1.3 handshake", [("Client", "browser"), ("Server", "www.example.com")], [
        (0, 1, "ClientHello  versions, suites, key share"), (1, 0, "ServerHello  key share", "reply"),
        (1, 0, "{Certificate, CertificateVerify}", "reply"), (1, 0, "{Finished}", "reply"), (0, 0, "check cert chain"),
        (0, 1, "{Finished}"), (0, 1, "application data (encrypted)")], width=720)
    seq("vpn-tunnel", "VPN: packets wrapped in an encrypted tunnel", [("Laptop", "VPN client"), ("Internet", ""), ("VPN gateway", "firewall"), ("Server", "10.10.30.20")], [
        (0, 2, "IKE / TLS: authenticate + MFA"), (2, 0, "keys agreed", "reply"), (0, 1, "encrypted outer packet"), (1, 2, "→ gateway public IP"),
        (2, 2, "decrypt, unwrap"), (2, 3, "original packet"), (3, 2, "reply", "reply"), (2, 0, "encrypted back", "reply")], width=860)
    flow("siem-pipeline", "SIEM pipeline", [("Collect", "agents, syslog"), ("Parse", "normalise fields"), ("Enrich", "intel, assets"),
                                            ("Correlate", "rules"), ("Alert", "SOC queue")], notes="Logs are kept for investigation and threat hunting (retention).")
    flow("osi-encapsulation", "Encapsulation down the stack", [("Application data", "HTTP request"), ("+ TCP header → segment", "ports 51000 → 443"),
                                                              ("+ IP header → packet", "10.10.20.15 → 203.0.113.80"),
                                                              ("+ Ethernet header → frame", "MAC → MAC (gateway)"), ("Bits on the wire", "copper, fibre, radio")], vertical=True)
    flow("dmarc-check", "How a receiver checks DMARC", [("SPF", "MAIL FROM allowed?"), ("DKIM", "signature valid?"), ("Alignment", "matches From: domain?"),
                                                       ("Policy", "none / quarantine / reject"), ("Report", "rua aggregate")],
         notes="DMARC passes if SPF or DKIM passes AND is aligned with the visible From domain.")
    flow("purple-loop", "Purple team loop", [("Pick", "ATT&CK technique"), ("Run", "lab, Atomic Red Team"), ("Check", "logs, SIEM"),
                                             ("Fix", "log source, rule, block"), ("Re-run", "record result")])
    flow("incident-first-hour", "First hour of an incident", [("Isolate", "network, not power"), ("Protect backups", "disconnect"), ("Secure admins", "reset, revoke"),
                                                              ("Preserve evidence", "logs, notes"), ("Escalate & report", "lead, CERT")])
    print(f"diagrams written to {OUT}")


if __name__ == "__main__":
    main()
