"""Definitions of the box-and-arrow diagrams. Run: python3 tools/diagrams_boxes.py (build.py calls it too)"""
from diagram_draw import svg, OUT

# box: (x, y, w, h, label, sublabel, colour)   arrow: (from, to, label, "solid"|"dash", colour)
D = {}

D["windows-laps"] = ("Windows LAPS: the device rotates and stores its own password", 760, 400, {
    "pol": (30, 170, 170, 56, "Policy", "GPO or Intune", "b"),
    "dev": (290, 168, 180, 60, "Windows device", "checks every hour", "g"),
    "acc": (290, 310, 180, 56, "Local admin account", "random password", "o"),
    "adm": (560, 56, 170, 50, "Helpdesk / admin", "Get-LapsADPassword", "s"),
    "ad": (560, 170, 170, 56, "Active Directory", "password + expiry", "p"),
    "en": (560, 300, 170, 56, "Microsoft Entra ID", "or here", "p"),
}, [("pol", "dev", "settings"), ("dev", "acc", "sets"), ("dev", "ad", "writes"),
    ("dev", "en", "or writes", "dash"), ("adm", "ad", "reads", "solid", "s")])

D["pki-chain"] = ("Two-tier PKI: chain of trust", 760, 380, {
    "root": (280, 60, 200, 60, "Root CA", "offline, self-signed", "o"),
    "iss": (280, 170, 200, 60, "Issuing CA", "enterprise CA in AD", "g"),
    "user": (60, 290, 190, 56, "User certificates", "smart card, e-mail", "b"),
    "comp": (285, 290, 190, 56, "Computer / server", "TLS, 802.1X, RDP", "b"),
    "crl": (510, 290, 190, 56, "CRL / OCSP", "revocation status", "s"),
}, [("root", "iss", "signs"), ("iss", "user", "issues"), ("iss", "comp", "issues"), ("iss", "crl", "publishes", "dash", "s")])

D["entra-sync"] = ("Hybrid identity: AD to Microsoft Entra ID", 760, 300, {
    "ad": (30, 110, 170, 64, "Active Directory", "users, groups", "b"),
    "sync": (295, 110, 170, 64, "Sync engine", "Connect or Cloud Sync", "g"),
    "en": (560, 110, 170, 64, "Microsoft Entra ID", "Microsoft 365, apps", "p"),
    "u": (560, 220, 170, 50, "User sign-in", "PHS, PTA or federation", "s"),
}, [("ad", "sync", "reads"), ("sync", "en", "30 min"), ("u", "en", "signs in", "solid", "s")])

D["ospf-bgp"] = ("OSPF inside, BGP between autonomous systems", 760, 360, {
    "r1": (40, 80, 150, 50, "Core router", "area 0", "g"),
    "r2": (40, 230, 150, 50, "Branch router", "area 1", "g"),
    "r3": (250, 155, 150, 50, "Edge router", "AS 65010", "g"),
    "isp1": (540, 80, 180, 50, "Provider A", "AS 64496", "o"),
    "isp2": (540, 230, 180, 50, "Provider B", "AS 64511", "o"),
}, [("r1", "r2", "OSPF"), ("r1", "r3", "OSPF"), ("r2", "r3", "OSPF"),
    ("r3", "isp1", "eBGP", "solid", "o"), ("r3", "isp2", "eBGP", "solid", "o")],
    "Example AS numbers 64496 to 64511 are reserved for documentation (RFC 5398).")

D["dot1x"] = ("802.1X: nothing passes until RADIUS says yes", 760, 300, {
    "sup": (30, 110, 170, 64, "Supplicant", "laptop, phone", "b"),
    "auth": (295, 110, 170, 64, "Authenticator", "AP, controller, switch", "g"),
    "rad": (560, 110, 170, 64, "RADIUS server", "NPS", "p"),
    "ad": (560, 220, 170, 50, "AD / internal CA", "accounts, certificates", "s"),
}, [("sup", "auth", "EAPOL"), ("auth", "rad", "UDP 1812"), ("rad", "ad", "checks", "solid", "s")])

D["failover-cluster"] = ("Failover cluster: nodes, storage, witness", 760, 370, {
    "n1": (40, 170, 180, 60, "Node 1", "CLX-HV01", "g"),
    "n2": (540, 170, 180, 60, "Node 2", "CLX-HV02", "g"),
    "role": (290, 60, 180, 60, "Role", "VM, file server, SQL", "b"),
    "csv": (290, 270, 180, 60, "Shared storage", "CSV, SAN, S2D", "o"),
    "wit": (560, 290, 160, 50, "Witness", "disk, share or cloud", "p"),
}, [("role", "n1", "runs on"), ("role", "n2", "fails over", "dash"),
    ("n1", "csv", ""), ("n2", "csv", ""), ("n2", "wit", "vote", "dash", "p")])

D["dfs"] = ("DFS: one path, several servers", 760, 320, {
    "cl": (40, 125, 170, 60, "Client", "opens the path", "b"),
    "ns": (270, 50, 220, 60, "Namespace", "\\\\cyberlabx.lab\\files", "g"),
    "fs1": (270, 200, 200, 60, "CLX-FS01", "Finance$ (site A)", "o"),
    "fs2": (540, 200, 190, 60, "CLX-FS02", "Finance$ (site B)", "o"),
}, [("cl", "ns", "referral"), ("cl", "fs1", "connects"), ("fs1", "fs2", "DFS-R", "dash", "o")])

D["backup-32110"] = ("Backup rule 3-2-1-1-0", 760, 300, {
    "a": (30, 100, 130, 80, "3", "copies", "g"),
    "b": (175, 100, 130, 80, "2", "media types", "g"),
    "c": (320, 100, 130, 80, "1", "off-site", "b"),
    "d": (465, 100, 130, 80, "1", "offline / immutable", "o"),
    "e": (610, 100, 130, 80, "0", "restore errors", "p"),
}, [], "Production + 2 backups, on disk and object or tape, one far away, one out of reach, all tested.")

D["rds-roles"] = ("Remote Desktop Services roles", 760, 360, {
    "u": (30, 150, 140, 56, "User", "RDP client", "b"),
    "gw": (210, 80, 170, 56, "RD Gateway", "HTTPS 443", "g"),
    "web": (210, 220, 170, 56, "RD Web Access", "/RDWeb feed", "g"),
    "cb": (420, 150, 150, 56, "Connection Broker", "load, reconnect", "p"),
    "sh": (600, 80, 140, 56, "Session Hosts", "collection", "o"),
    "lic": (600, 230, 140, 56, "RD Licensing", "CALs", "s"),
}, [("u", "gw", "tunnel"), ("u", "web", "app list", "dash"), ("gw", "cb", ""),
    ("cb", "sh", ""), ("sh", "lic", "asks CAL", "dash", "s")])

D["ransomware-24h"] = ("Ransomware: the first 24 hours", 760, 260, {
    "a": (30, 90, 160, 90, "Contain", "hour 0-1: isolate", "r"),
    "b": (215, 90, 160, 90, "Protect", "hour 1-4: backups", "o"),
    "c": (400, 90, 160, 90, "Scope + report", "hour 4-24", "b"),
    "d": (585, 90, 150, 90, "Restore", "entry point closed", "g"),
}, [("a", "b", ""), ("b", "c", ""), ("c", "d", "")])

D["time-sync"] = ("Windows time: who gets time from whom", 760, 320, {
    "ext": (30, 90, 170, 64, "Outside source", "NTP server or GPS clock", "o"),
    "pdc": (295, 90, 170, 64, "PDC emulator", "forest root domain", "g"),
    "dc": (560, 90, 170, 64, "Other DCs", "Type NT5DS", "g"),
    "mem": (560, 220, 170, 64, "Members and PCs", "Type NT5DS", "b"),
    "sa": (30, 220, 170, 64, "Stand-alone PC", "Type NTP", "s"),
}, [("ext", "pdc", "UDP 123"), ("pdc", "dc", "signed NTP"), ("dc", "mem", "signed NTP"),
    ("sa", "ext", "NTP", "dash", "s")],
    "Inside the forest the time packets are signed. A manual peer outside the forest is not authenticated.")

D["password-order"] = ("Protect an account, in this order", 760, 220, {
    "a": (30, 80, 150, 80, "Unique", "one per account", "g"),
    "b": (215, 80, 150, 80, "Long", "15 characters or more", "g"),
    "c": (400, 80, 150, 80, "In a manager", "not in your head", "b"),
    "d": (585, 80, 150, 80, "MFA on top", "passkey if possible", "p"),
}, [("a", "b", ""), ("b", "c", ""), ("c", "d", "")])

D["mfa-phishing"] = ("A fake sign-in page: code or passkey", 760, 330, {
    "u": (30, 135, 140, 64, "User", "opens a fake link", "b"),
    "c": (290, 70, 180, 64, "Fake page", "asks for the code", "r"),
    "r": (590, 70, 140, 64, "Real site", "attacker is in", "r"),
    "p": (290, 210, 180, 64, "Fake page", "asks for a passkey", "s"),
    "n": (590, 210, 140, 64, "Blocked", "wrong site name", "g"),
}, [("u", "c", "types code"), ("c", "r", "relays"), ("u", "p", "passkey", "dash", "g"), ("p", "n", "no key", "dash", "g")],
    "A code can be typed anywhere. A passkey only answers the site where it was created.")

D["password-vault"] = ("End-to-end encrypted vault", 760, 300, {
    "m": (30, 90, 160, 64, "Master passphrase", "known only to you", "o"),
    "d": (300, 90, 170, 64, "Your device", "encrypts, decrypts", "g"),
    "s": (590, 90, 150, 64, "Provider", "unreadable data", "s"),
    "o": (300, 210, 170, 56, "Second device", "same passphrase", "b"),
}, [("m", "d", "makes the key"), ("d", "s", "encrypted"), ("s", "o", "sync", "dash", "b")],
    "The provider never receives the passphrase or the key.")

D["email-encryption"] = ("Who can read your e-mail?", 760, 260, {
    "a": (30, 80, 220, 100, "TLS only", "both providers can read", "r"),
    "b": (270, 80, 220, 100, "Zero-access storage", "unreadable once stored", "o"),
    "c": (510, 80, 220, 100, "End-to-end", "sender and recipient only", "g"),
}, [], "In all three cases, the subject and the addresses are not end-to-end encrypted.")

D["gpu-memory"] = ("What fills the memory of a graphics card", 760, 260, {
    "a": (30, 80, 220, 100, "The model", "parameters x bits", "g"),
    "b": (270, 80, 220, 100, "The context", "length of the conversation", "b"),
    "c": (510, 80, 220, 100, "Everything else", "screen, other programs", "s"),
}, [], "If the total is larger than the card, part moves to main memory and slows down.")

if __name__ == "__main__":
    for name, spec in D.items():
        (OUT / f"{name}.svg").write_text(svg(*spec), encoding="utf-8")
        print("wrote", name)
