#!/usr/bin/env bash
# =============================================================================
# SYNOPSIS
#   Reports on a Proxmox VE node or cluster through the API: cluster and quorum
#   state, nodes, guests, storage use, and guests that no backup job covers.
#
# DESCRIPTION
#   Read-only. It uses "pvesh get", which calls the Proxmox VE API directly
#   from the shell without the web server. It only reads three API paths:
#   /cluster/status, /cluster/resources and /cluster/backup-info/not-backed-up.
#   It never starts, stops, migrates or deletes anything.
#   Findings marked CHECK:
#   - the cluster has no quorum, or a node is offline
#   - a guest has a configuration lock (a task may have failed or still run)
#   - a storage or a node root disk is more than 85 percent full
#   - a node uses more than 90 percent of its memory
#   - a guest (not a template) is not covered by any backup job
#   With -o FILE the list of guests is also written to a CSV file.
#
# REQUIREMENTS
#   A Proxmox VE node, root (pvesh only works as root), python3.
#
# EXAMPLE
#   ./clx-proxmox-report.sh
#   Prints the report on screen. Run it as root on a Proxmox VE node.
#
# EXAMPLE
#   ./clx-proxmox-report.sh -o /tmp/clx-pve-guests.csv
#   Prints the report and writes the guests to a CSV file.
#
# NOTES
#   CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
# =============================================================================
set -u

out=""
while getopts "o:h" opt; do
    case "$opt" in
        o) out="$OPTARG" ;;
        *) echo "Usage: $0 [-o guests.csv]" >&2; exit 2 ;;
    esac
done

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root: pvesh only works as root." >&2
    exit 1
fi
for tool in pvesh python3; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "$tool not found: run this on a Proxmox VE node." >&2
        exit 1
    fi
done

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# Read the three API paths. A failed call stops the report with pvesh's own message.
pvesh get /cluster/status --output-format json > "$tmp/status.json" || { echo "pvesh get /cluster/status failed" >&2; exit 1; }
pvesh get /cluster/resources --output-format json > "$tmp/resources.json" || { echo "pvesh get /cluster/resources failed" >&2; exit 1; }
if ! pvesh get /cluster/backup-info/not-backed-up --output-format json > "$tmp/nobackup.json" 2>"$tmp/nobackup.err"; then
    echo "[]" > "$tmp/nobackup.json"      # older versions may not have this path: the report says so
    echo "no-backup-info" > "$tmp/nobackup.flag"
fi

python3 - "$tmp" "$out" <<'PY'
import csv, json, sys, os

tmp, out = sys.argv[1], sys.argv[2]
load = lambda n: json.load(open(os.path.join(tmp, n), encoding="utf-8"))
status, res, nobackup = load("status.json"), load("resources.json"), load("nobackup.json")
GIB = 1024 ** 3
findings = []

def pct(used, total):
    return (100.0 * used / total) if total else 0.0

print("== Cluster")
cluster = [x for x in status if x.get("type") == "cluster"]
nodes = [x for x in status if x.get("type") == "node"]
if cluster:
    c = cluster[0]
    quorate = bool(c.get("quorate"))
    print(f"Name {c.get('name')}  nodes {c.get('nodes')}  quorate {'yes' if quorate else 'no'}")
    if not quorate:
        findings.append("cluster has no quorum: it is read-only until a majority of votes is back")
else:
    print("Single node, no cluster")
for n in nodes:
    print(f"  node {n.get('name'):<16} ip {n.get('ip', '-'):<16} online {'yes' if n.get('online') else 'no'}")
    if not n.get("online"):
        findings.append(f"node {n.get('name')} is offline")

print()
print("== Nodes")
for n in sorted((x for x in res if x.get("type") == "node"), key=lambda x: x.get("node", "")):
    mem = pct(n.get("mem", 0), n.get("maxmem", 0))
    root = pct(n.get("disk", 0), n.get("maxdisk", 0))
    days = int(n.get("uptime", 0) // 86400)
    print(f"  {n.get('node'):<16} cpu {n.get('cpu', 0) * 100:5.1f}% of {n.get('maxcpu', '-')} CPUs  "
          f"memory {mem:5.1f}%  root disk {root:5.1f}%  up {days} days")
    if mem > 90:
        findings.append(f"node {n.get('node')}: memory {mem:.0f}% used")
    if root > 85:
        findings.append(f"node {n.get('node')}: root disk {root:.0f}% full")

print()
print("== Guests")
guests = sorted((x for x in res if x.get("type") in ("qemu", "lxc")), key=lambda x: x.get("vmid", 0))
print(f"  {'VMID':<6} {'Type':<5} {'Name':<22} {'Node':<14} {'Status':<9} {'RAM GiB':>8} {'Disk GiB':>9}")
for g in guests:
    flag = " (template)" if g.get("template") else ""
    print(f"  {g.get('vmid'):<6} {g.get('type'):<5} {str(g.get('name', '-'))[:22]:<22} {g.get('node', '-'):<14} "
          f"{g.get('status', '-'):<9} {g.get('maxmem', 0) / GIB:8.1f} {g.get('maxdisk', 0) / GIB:9.1f}{flag}")
    if g.get("lock"):
        findings.append(f"guest {g.get('vmid')} ({g.get('name', '-')}) has a lock: {g.get('lock')}. Check for a running task before you unlock it")
if not guests:
    print("  none")

print()
print("== Storage")
for s in sorted((x for x in res if x.get("type") == "storage"), key=lambda x: (x.get("storage", ""), x.get("node", ""))):
    use = pct(s.get("disk", 0), s.get("maxdisk", 0))
    shared = "shared" if s.get("shared") else "local"
    print(f"  {s.get('storage'):<18} on {s.get('node'):<14} {shared:<6} {s.get('status', '-'):<10} "
          f"{s.get('disk', 0) / GIB:8.1f} of {s.get('maxdisk', 0) / GIB:8.1f} GiB ({use:4.1f}%)  {s.get('content', '')}")
    if use > 85:
        findings.append(f"storage {s.get('storage')} on {s.get('node')}: {use:.0f}% full")

print()
print("== Backup coverage")
templates = {g.get("vmid") for g in guests if g.get("template")}
missing = [x for x in nobackup if x.get("vmid") not in templates]
if os.path.exists(os.path.join(tmp, "nobackup.flag")):
    print("  The API path /cluster/backup-info/not-backed-up is not available here: not checked.")
elif missing:
    for x in sorted(missing, key=lambda x: x.get("vmid", 0)):
        print(f"  not in any backup job: {x.get('vmid')} {x.get('name', '-')} ({x.get('type')})")
        findings.append(f"guest {x.get('vmid')} ({x.get('name', '-')}) is not covered by any backup job")
else:
    print("  every guest is in a backup job")

print()
print("== Findings")
if findings:
    for f in findings:
        print("CHECK " + f)
else:
    print("none")

if out:
    with open(out, "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        w.writerow(["VMID", "Type", "Name", "Node", "Status", "Template", "Lock", "MaxMemGiB", "MaxDiskGiB"])
        for g in guests:
            w.writerow([g.get("vmid"), g.get("type"), g.get("name", ""), g.get("node", ""), g.get("status", ""),
                        "yes" if g.get("template") else "no", g.get("lock", ""),
                        round(g.get("maxmem", 0) / GIB, 1), round(g.get("maxdisk", 0) / GIB, 1)])
    print(f"\nGuests written to {out}")
PY
