#!/usr/bin/env bash
# =============================================================================
# SYNOPSIS
#   Lists every listening TCP and UDP port with the owning process.
#
# DESCRIPTION
#   Read-only. Wraps "ss -tulpn" and highlights ports open on all interfaces
#   (0.0.0.0 or [::]), which are reachable from the network unless a firewall
#   blocks them. Services that only need local access should bind to 127.0.0.1.
#
# REQUIREMENTS
#   iproute2 (ss). Root to see process names of other users.
#
# EXAMPLE
#   sudo ./clx-listening-ports.sh
#
# NOTES
#   CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
# =============================================================================
set -u

printf '%-5s %-28s %-8s %s\n' "PROTO" "LOCAL ADDRESS" "EXPOSED" "PROCESS"
ss -H -tulpn | while read -r proto state recvq sendq local peer process; do
    case "$local" in
        0.0.0.0:*|\[::\]:*|\*:*) exposed="ALL" ;;
        127.*|\[::1\]:*)         exposed="local" ;;
        *)                       exposed="iface" ;;
    esac
    proc="$(printf '%s' "${process:-}" | sed -E 's/.*\(\("([^"]+)",pid=([0-9]+).*/\1 (pid \2)/')"
    printf '%-5s %-28s %-8s %s\n' "$proto" "$local" "$exposed" "$proc"
done | sort -k3,3 -k2,2
