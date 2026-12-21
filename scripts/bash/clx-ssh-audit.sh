#!/usr/bin/env bash
# =============================================================================
# SYNOPSIS
#   Audits the effective OpenSSH server settings against a hardened baseline.
#
# DESCRIPTION
#   Read-only. Uses "sshd -T", which prints the settings sshd really uses after
#   reading sshd_config and every file in sshd_config.d/. Each line is marked
#   OK or CHECK. Nothing is changed.
#
# REQUIREMENTS
#   OpenSSH server, root (sshd -T needs to read the host keys).
#
# EXAMPLE
#   sudo ./clx-ssh-audit.sh
#
# NOTES
#   CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
# =============================================================================
set -u

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root: sudo $0" >&2
    exit 1
fi

# Effective configuration, lower-case keys
if ! command -v sshd >/dev/null 2>&1; then
    echo "sshd not found: is the OpenSSH server installed?" >&2
    exit 1
fi
if ! cfg="$(sshd -T 2>&1)"; then
    echo "sshd -T failed:" >&2
    printf '%s\n' "$cfg" >&2        # show sshd's own error (bad option, missing /run/sshd, ...)
    exit 1
fi

check() {   # check <key> <expected value> <why>
    local key="$1" want="$2" why="$3" have
    have="$(printf '%s\n' "$cfg" | awk -v k="$key" '$1 == k { $1 = ""; sub(/^ /, ""); print; exit }')"
    if [ "$have" = "$want" ]; then
        printf '[OK]    %-28s %s\n' "$key" "$have"
    else
        printf '[CHECK] %-28s %s (expected: %s) - %s\n' "$key" "${have:-<unset>}" "$want" "$why"
    fi
}

echo "OpenSSH effective settings on $(hostname)"
echo "------------------------------------------"
check permitrootlogin          no   "log in as a normal user, then sudo"
check passwordauthentication   no   "use keys only"
check permitemptypasswords     no   "never allow empty passwords"
check pubkeyauthentication     yes  "keys must stay enabled"
check kbdinteractiveauthentication no "avoids password prompts through PAM"
check x11forwarding            no   "no GUI forwarding on servers"
check allowtcpforwarding       no   "no tunnels unless needed"
check maxauthtries             3    "fewer guesses per connection"
check logingracetime           30   "drop idle unauthenticated sessions fast"
check clientaliveinterval      300  "detect dead sessions"

echo
echo "Who may log in (empty = everyone with a valid account):"
printf '%s\n' "$cfg" | grep -E '^(allowusers|allowgroups|denyusers|denygroups) ' || echo "  no AllowUsers / AllowGroups restriction"
