"""Builds the practice files of content/training/pcap-and-log-exercises.md. Everything is synthetic and repeatable (fixed seed).
Usage: python tools/make_exercises.py   (needs scapy; the site build does not)"""
import csv
import datetime as dt
import random
from pathlib import Path

from scapy.all import DNS, DNSQR, DNSRR, IP, TCP, UDP, Ether, Raw, wrpcap

OUT = Path(__file__).resolve().parent.parent / "site" / "exercises"
T0 = dt.datetime(2026, 12, 14, 8, 0, tzinfo=dt.timezone.utc).timestamp()
R = random.Random(2026)
mac = lambda ip: "02:00:" + ":".join(f"{int(x):02x}" for x in ip.split("."))


def eth(s, d):
    return Ether(src=mac(s), dst=mac(d)) / IP(src=s, dst=d, ttl=64 if s.startswith("10.") else 52)


def tcp(pk, t, c, s, port, sport, talk, close=True):
    """Handshake, exchanges [(from_client, bytes)], close."""
    a, b = R.randrange(1 << 30), R.randrange(1 << 30)
    f = lambda cl, flags, data=b"": pk.append((t[0], (eth(c, s) if cl else eth(s, c)) / TCP(sport=sport if cl else port, dport=port if cl else sport, flags=flags, seq=a if cl else b, ack=0 if flags == "S" else (b if cl else a)) / (Raw(data) if data else b"")))
    step = lambda d=0.02: t.__setitem__(0, t[0] + d + R.random() * 0.01)
    f(True, "S"); a += 1; step()
    f(False, "SA"); b += 1; step()
    f(True, "A"); step()
    for cl, data in talk:
        f(cl, "PA", data)
        if cl: a += len(data)
        else: b += len(data)
        step(); f(not cl, "A"); step()
    if close:
        f(True, "FA"); a += 1; step(); f(False, "FA"); b += 1; step(); f(True, "A")


def dns(pk, t, c, name, answer, qtype="A"):
    s, i, sp = "10.10.10.10", R.randrange(65536), R.randrange(49152, 65000)
    pk.append((t, eth(c, s) / UDP(sport=sp, dport=53) / DNS(id=i, rd=1, qd=DNSQR(qname=name, qtype=qtype))))
    pk.append((t + .012, eth(s, c) / UDP(sport=53, dport=sp) / DNS(id=i, qr=1, rd=1, ra=1, qd=DNSQR(qname=name, qtype=qtype), an=DNSRR(rrname=name, type=qtype, ttl=60, rdata=answer))))


def save(name, pk):
    out = []
    for t, p in sorted(pk, key=lambda x: x[0]):
        p.time = t
        out.append(p)
    wrpcap(str(OUT / name), out)


def http(host, path, body=None, agent="Mozilla/5.0 (Windows NT 10.0; Win64; x64)"):
    h = f"{'POST' if body else 'GET'} {path} HTTP/1.1\r\nHost: {host}\r\nUser-Agent: {agent}\r\n" + (f"Content-Length: {len(body)}\r\n" if body else "") + "\r\n"
    return h.encode() + (body or b"")


def beacon():
    pk, sites = [], {"intranet.example.com": "192.0.2.10", "news.example.org": "192.0.2.20", "updates.example.net": "192.0.2.30"}
    for n in range(70):   # ordinary browsing from four PCs
        c, (h, ip), t = f"10.10.20.{R.choice([11, 14, 21, 27])}", R.choice(list(sites.items())), T0 + R.random() * 3600
        dns(pk, t, c, h, ip)
        tcp(pk, [t + .05], c, ip, 80, R.randrange(49152, 65000), [(True, http(h, R.choice(["/", "/news", "/img/logo.png"]))), (False, b"HTTP/1.1 200 OK\r\nContent-Length: 400\r\n\r\n" + b"x" * 400)])
    dns(pk, T0 + 299, "10.10.20.21", "cdn-metrics.example", "198.51.100.23")
    for n in range(50):   # beacon: every 60 s, 2 s of jitter
        t = T0 + 300 + 60 * n + R.uniform(-2, 2)
        tcp(pk, [t], "10.10.20.21", "198.51.100.23", 80, 50000 + n, [(True, http("cdn-metrics.example", "/api/status", b"id=CLX-WS21&s=idle", "WinUpdate/1.0")), (False, b"HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok")])
    for n in range(40):   # DNS tunnel: long random TXT names
        lab = "".join(R.choice("abcdefghijklmnopqrstuvwxyz234567") for _ in range(48))
        dns(pk, T0 + 1500 + n * 1.5, "10.10.20.21", f"{n:03}.{lab}.t.files-sync.example", b"ok", "TXT")
    save("exercise-1-beacon.pcap", pk)


def scan():
    pk, a, v = [], "10.10.30.50", "10.10.10.15"
    ports = list(range(1, 1025)); R.shuffle(ports)
    for n, p in enumerate(ports):
        t, sp, sq = T0 + 60 + n * .02, 40000 + n, R.randrange(1 << 30)
        pk.append((t, eth(a, v) / TCP(sport=sp, dport=p, flags="S", seq=sq, window=1024)))
        up = p in (21, 80, 445)
        pk.append((t + .001, eth(v, a) / TCP(sport=p, dport=sp, flags="SA" if up else "RA", seq=5 if up else 0, ack=sq + 1)))
        if up:
            pk.append((t + .002, eth(a, v) / TCP(sport=sp, dport=p, flags="R", seq=sq + 1)))
    guesses = ["Password1", "Welcome1", "Summer2026", "backup", "Backup2025", "admin123", "letmein", "Backup2026!"]
    for n, w in enumerate(guesses):
        good = n == len(guesses) - 1
        talk = [(False, b"220 CLX-FTP01 ready\r\n"), (True, b"USER svc-backup\r\n"), (False, b"331 Password required\r\n"), (True, f"PASS {w}\r\n".encode()),
                (False, b"230 Logged in\r\n" if good else b"530 Login incorrect\r\n")]
        if good:
            talk += [(True, b"CWD /exports\r\n"), (False, b"250 OK\r\n"), (True, b"RETR hr-export.zip\r\n"), (False, b"150 Opening data connection (48211 bytes)\r\n"), (False, b"226 Transfer complete\r\n")]
        tcp(pk, [T0 + 120 + n * 4], a, v, 21, 45000 + n, talk)
    save("exercise-2-scan-ftp.pcap", pk)


def logs():
    rows, base = [], dt.datetime(2026, 12, 14, 6, 0)
    add = lambda t, i, user, src, ip, note, by="": rows.append([t.strftime("%Y-%m-%dT%H:%M:%SZ"), i, "CLX-DC01", user, by, src, ip, note])
    users = [f"user{n:02}" for n in range(1, 31)]
    for _ in range(260):   # normal day
        t, u = base + dt.timedelta(seconds=R.randrange(36000)), R.choice(users)
        n = int(u[4:])
        if R.random() < .06:
            add(t, 4625, u, f"CLX-WS{n:02}", f"10.10.20.{n}", "Bad password")
        else:
            add(t, 4624, u, f"CLX-WS{n:02}", f"10.10.20.{n}", "Logon type 3")
    t = base + dt.timedelta(hours=3, minutes=12)
    for n, u in enumerate(users):   # one password, thirty accounts
        x = t + dt.timedelta(seconds=n * 4)
        add(x, 4624 if u == "user17" else 4625, u, "CLX-WS07", "10.10.20.7", "Logon type 3" if u == "user17" else "Bad password")
    t += dt.timedelta(minutes=9)
    add(t, 4672, "user17", "CLX-WS07", "10.10.20.7", "Special privileges assigned")
    add(t + dt.timedelta(minutes=2), 4720, "svc-print2", "CLX-WS07", "10.10.20.7", "User account created", "user17")
    add(t + dt.timedelta(minutes=3), 4728, "svc-print2", "CLX-WS07", "10.10.20.7", "Member added to global group: Domain Admins", "user17")
    add(t + dt.timedelta(minutes=6), 4624, "svc-print2", "CLX-WS07", "10.10.20.7", "Logon type 10")
    add(t + dt.timedelta(minutes=11), 1102, "svc-print2", "CLX-DC01", "10.10.10.10", "The audit log was cleared")
    with open(OUT / "exercise-3-logons.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh, lineterminator="\n")
        w.writerow(["time_utc", "event_id", "computer", "account", "changed_by", "source_host", "source_ip", "detail"])
        w.writerows(sorted(rows))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    beacon(); scan(); logs()
