#!/usr/bin/env bash
# =============================================================================
# SYNOPSIS
#   Prints a one-screen health summary of a Linux server: OS, uptime, load,
#   memory, disks, failed services, pending updates, last reboots and logins.
#
# DESCRIPTION
#   Read-only. The first thing to run when you log on to a server you do not
#   know, or when someone says "the server is slow". Each section is skipped
#   quietly when its tool is missing, so it works on Debian, Ubuntu, RHEL,
#   Rocky, Alma and SUSE.
#   Flags: disks over 85 % full (space or inodes), failed systemd units,
#   memory available under 10 %, and a reboot-required marker.
#
# REQUIREMENTS
#   Bash, coreutils, procps. systemd for the services section. Run with sudo to
#   see every login and the package manager state.
#
# EXAMPLE
#   ./clx-linux-sysinfo.sh
#   ssh clx.admin@10.10.1.20 'bash -s' < clx-linux-sysinfo.sh
#
# NOTES
#   CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
# =============================================================================
set -u

have() { command -v "$1" >/dev/null 2>&1; }
title() { printf '\n== %s\n' "$1"; }

title "System"
. /etc/os-release 2>/dev/null && echo "OS       : ${PRETTY_NAME:-unknown}"
echo "Host     : $(hostname -f 2>/dev/null || hostname)"
echo "Kernel   : $(uname -r)"
echo "Uptime   : $(uptime -p 2>/dev/null || uptime)"
echo "Load     : $(cut -d' ' -f1-3 /proc/loadavg)  (CPUs: $(nproc))"

title "Memory"
free -h
avail=$(awk '/MemAvailable/ {a=$2} /MemTotal/ {t=$2} END {printf "%d", a*100/t}' /proc/meminfo)
[ "$avail" -lt 10 ] && echo "CHECK: only ${avail}% memory available"

title "Disks (CHECK = over 85 %)"
df -hP -x tmpfs -x devtmpfs -x squashfs -x overlay | awk 'NR==1 {print; next} {u=$5; sub("%","",u); print $0 (u+0>85 ? "   <- CHECK" : "")}'
df -iP -x tmpfs -x devtmpfs -x squashfs -x overlay | awk 'NR>1 {u=$5; sub("%","",u); if (u+0>85) print "CHECK inodes: " $6 " " $5}'

if have systemctl; then
    title "Failed services"
    failed=$(systemctl --failed --no-legend --plain 2>/dev/null)
    if [ -n "$failed" ]; then echo "$failed"; else echo "none"; fi
fi

title "Top 5 processes by CPU"
ps -eo pid,user,pcpu,pmem,comm --sort=-pcpu | head -6

title "Pending updates"
if have apt-get; then
    n=$(apt-get -s upgrade 2>/dev/null | grep -c '^Inst')
    s=$(apt-get -s upgrade 2>/dev/null | grep '^Inst' | grep -ci security)
    echo "$n package(s) to upgrade, $s from a security repository"
elif have dnf; then
    dnf -q check-update >/dev/null 2>&1; rc=$?
    [ $rc -eq 100 ] && echo "$(dnf -q check-update 2>/dev/null | grep -c '\.') package(s) to upgrade" || echo "up to date (or no repository access)"
elif have zypper; then
    zypper -q lu 2>/dev/null | grep -c '^v' | xargs -I{} echo "{} package(s) to upgrade"
fi
[ -f /var/run/reboot-required ] && echo "CHECK: reboot required ($(cat /var/run/reboot-required.pkgs 2>/dev/null | tr '\n' ' '))"
have needs-restarting && { needs-restarting -r >/dev/null 2>&1 || echo "CHECK: reboot required (needs-restarting)"; }

title "Last reboots"
last -x reboot 2>/dev/null | grep -v '^\(wtmp\|$\)' | head -3

title "Last logins"
last -n 8 -w 2>/dev/null | grep -v '^\(reboot\|wtmp\|$\)' | head -8
have lastb && [ "$(id -u)" -eq 0 ] && echo "Failed logins recorded: $(lastb 2>/dev/null | grep -vc '^$\|btmp begins')"
