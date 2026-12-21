#!/usr/bin/env bash
# =============================================================================
# SYNOPSIS
#   Reports on a Docker host: containers with state, restarts, health and
#   ports, risky settings (privileged, host network, docker.sock mounted),
#   and the disk space used by images, volumes and build cache.
#
# DESCRIPTION
#   Read-only: it only runs "docker ps", "docker inspect" and "docker system df".
#   It never prunes. Findings marked CHECK:
#   - a container restarting in a loop (RestartCount > 5) or unhealthy
#   - Privileged mode, or the host network, or the host PID namespace
#   - /var/run/docker.sock mounted inside a container (full control of the host)
#   - a port published on 0.0.0.0 (all interfaces). Docker writes its own
#     iptables rules, which can bypass a host firewall such as ufw.
#   Then "docker system df" shows what "docker system prune" could free.
#
# REQUIREMENTS
#   Docker Engine. Run as root or as a member of the docker group.
#
# EXAMPLE
#   sudo ./clx-docker-report.sh
#
# NOTES
#   CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
# =============================================================================
set -u

if ! command -v docker >/dev/null 2>&1; then
    echo "docker not found." >&2; exit 1
fi
if ! docker info >/dev/null 2>&1; then
    echo "Cannot talk to the Docker daemon (run with sudo, or add your account to the docker group)." >&2; exit 1
fi

echo "== Engine"
docker version --format 'Server {{.Server.Version}}  API {{.Server.APIVersion}}' 2>/dev/null

echo
echo "== Containers"
docker ps -a --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'

echo
echo "== Findings"
found=0
for id in $(docker ps -aq); do
    line=$(docker inspect --format \
      '{{.Name}}|{{.RestartCount}}|{{if .State.Health}}{{.State.Health.Status}}{{end}}|{{.HostConfig.Privileged}}|{{.HostConfig.NetworkMode}}|{{.HostConfig.PidMode}}|{{range .Mounts}}{{.Source}} {{end}}|{{range $p, $b := .NetworkSettings.Ports}}{{range $b}}{{.HostIp}}:{{.HostPort}} {{end}}{{end}}' "$id")
    IFS='|' read -r name restarts health priv net pid mounts ports <<< "$line"
    name=${name#/}
    [ "${restarts:-0}" -gt 5 ]           && { echo "CHECK $name: restarted $restarts times"; found=1; }
    [ "$health" = "unhealthy" ]          && { echo "CHECK $name: health check failing"; found=1; }
    [ "$priv" = "true" ]                 && { echo "CHECK $name: privileged container"; found=1; }
    [ "$net" = "host" ]                  && { echo "CHECK $name: uses the host network"; found=1; }
    [ "$pid" = "host" ]                  && { echo "CHECK $name: uses the host PID namespace"; found=1; }
    case "$mounts" in *docker.sock*)        echo "CHECK $name: docker.sock is mounted (root on the host)"; found=1;; esac
    for p in $ports; do
        case "$p" in 0.0.0.0:*|:::*|:*)    echo "CHECK $name: port published on all interfaces ($p)"; found=1;; esac
    done
done
[ $found -eq 0 ] && echo "none"

echo
echo "== Disk usage (what prune could reclaim)"
docker system df
