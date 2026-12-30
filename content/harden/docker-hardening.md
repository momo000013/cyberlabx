---
title: "Docker Engine hardening"
summary: "Harden a Docker host: who controls the daemon, rootless mode, non-root containers, fewer capabilities, resource limits, published ports and the firewall, secrets, logs and image scanning."
tldr: "Access to the daemon equals root: limit it and never expose it without TLS. Run containers as non-root, drop capabilities, set limits, publish ports only where needed (they bypass ufw) and never put secrets in images."
verified: 2026-12-23
attack: [T1611, T1610, T1609]
sources:
  - {title: "Docker Docs · Engine security", url: "https://docs.docker.com/engine/security/"}
  - {title: "Docker Docs · Linux post-installation steps", url: "https://docs.docker.com/engine/install/linux-postinstall/"}
  - {title: "Docker Docs · Protect the daemon socket", url: "https://docs.docker.com/engine/security/protect-access/"}
  - {title: "Docker Docs · Rootless mode", url: "https://docs.docker.com/engine/security/rootless/"}
  - {title: "Docker Docs · Isolate containers with a user namespace", url: "https://docs.docker.com/engine/security/userns-remap/"}
  - {title: "Docker Docs · docker container run", url: "https://docs.docker.com/reference/cli/docker/container/run/"}
  - {title: "Docker Docs · dockerd", url: "https://docs.docker.com/reference/cli/dockerd/"}
  - {title: "Docker Docs · Packet filtering and firewalls", url: "https://docs.docker.com/engine/network/packet-filtering-firewalls/"}
  - {title: "Docker Docs · Build secrets", url: "https://docs.docker.com/build/building/secrets/"}
  - {title: "Docker Docs · JSON file logging driver", url: "https://docs.docker.com/engine/logging/drivers/json-file/"}
  - {title: "Docker Docs · Docker Scout quickstart", url: "https://docs.docker.com/scout/quickstart/"}
  - {title: "Docker · Docker Bench for Security", url: "https://github.com/docker/docker-bench-security"}
  - {title: "Docker Docs · Resource constraints", url: "https://docs.docker.com/engine/containers/resource_constraints/"}
  - {title: "Docker Docs · Live restore", url: "https://docs.docker.com/engine/daemon/live-restore/"}
  - {title: "Docker Docs · Port publishing", url: "https://docs.docker.com/engine/network/port-publishing/"}
  - {title: "Docker Docs · Building best practices", url: "https://docs.docker.com/develop/develop-images/dockerfile_best-practices/"}
---

## Before you start

- You need: `sudo` on the host and the list of containers with what each one really needs.
- Good to know: several settings below apply only to new or recreated containers, and `userns-remap` hides existing images and containers. Test first.

## Who controls the daemon

- Members of the `docker` group have root-level privileges. Treat the list like the sudoers file.
- Never mount `/var/run/docker.sock` into a container: it gives that container control of the daemon.
- For remote administration use SSH (`docker context create --docker host=ssh://clx.admin@CLX-SRV01 clx-srv01`). If the API must listen on TCP, require mutual TLS with `--tlsverify` (port 2376). Never expose it without.
- Consider **rootless mode**, where the daemon itself runs as a normal user, or `"userns-remap": "default"` so that root in a container is not root on the host.

## Containers

```bash extract
docker run -d --name web \
  --user 10001:10001 \
  --cap-drop ALL \
  --security-opt no-new-privileges \
  --read-only --tmpfs /run:rw,noexec,nosuid,size=65536k \
  --memory 512m --cpus 1.5 --pids-limit 200 \
  -p 127.0.0.1:8080:8080 \
  registry.cyberlabx.lab/web:1.4
```

- `USER` in the Dockerfile with a numeric UID, so that the image is non-root by default.
- Add back a capability with `--cap-add` only when the application needs it.
- Keep the default seccomp profile; avoid `--privileged`, which removes most isolation.
- Containers have no resource limit by default.

## Daemon settings

`/etc/docker/daemon.json`:

```json extract
{
  "icc": false,
  "no-new-privileges": true,
  "live-restore": true,
  "log-driver": "json-file",
  "log-opts": { "max-size": "10m", "max-file": "3" }
}
```

`icc: false` stops traffic between containers on the default bridge. Without `max-size`, JSON logs grow without limit. A setting given both as a daemon flag and in this file stops the daemon from starting.

## Ports and firewall

A published port is reachable from outside by default, and it **bypasses ufw rules**. Publish on `127.0.0.1` behind a reverse proxy, or filter in front of the host. Do not set `"iptables": false` as a shortcut.

## Images and secrets

- Never pass secrets with `ARG` or `ENV`: they stay in the image. Use build secrets (`docker build --secret` with `RUN --mount=type=secret`), and Compose or Swarm secrets at run time.
- Pin base images by digest and update them on a schedule; rebuild with `--pull`.
- Scan images, for example with `docker scout cves`.

## Check

:::cards
## Read-only
getent group docker — who is root-equivalent through Docker
docker info — security options, cgroup driver, logging driver
docker ps --format '{{.Names}} {{.Ports}}' — published ports
docker inspect web — user, capabilities, mounts and limits of one container
## Scan
docker scout quickview registry.cyberlabx.lab/web:1.4 — vulnerability summary
sudo sh docker-bench-security.sh — host and daemon checks
:::

Docker Bench is based on an older CIS Docker Benchmark than current engines: treat its result as a checklist, not a verdict.

## Pitfalls

- Rootless mode changes things: ports below 1024 need extra configuration, and resource limits need cgroup v2 with systemd.
- A firewall that looks closed can still expose a container port: test from another machine.
- A read-only file system breaks applications that write beside their code: add volumes or `tmpfs` for those paths.

## Related scripts and tools

- Script [clx-docker-report.sh](../scripts/clx-docker-report.html): privileged containers, host network, mounted socket, ports and disk use.
- [Docker CLI](../commands/docker-cli.html) and [Linux server hardening](linux-hardening.html).
