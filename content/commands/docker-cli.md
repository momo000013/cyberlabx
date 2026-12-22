---
title: "Docker CLI"
summary: "The Docker commands an admin needs: run and inspect containers, logs, exec, images, volumes, networks, Docker Compose, clean-up, and a few security checks."
tldr: "docker ps, logs and exec cover most troubleshooting. Images are templates, containers are running copies, volumes hold the data that must survive. Use Docker Compose files instead of long docker run lines. docker system prune deletes everything not in use: read what it lists before you confirm."
verified: 2026-12-22
sources:
  - {title: "Docker Docs · docker CLI reference", url: "https://docs.docker.com/reference/cli/docker/"}
  - {title: "Docker Docs · docker compose", url: "https://docs.docker.com/reference/cli/docker/compose/"}
  - {title: "Docker Docs · Volumes", url: "https://docs.docker.com/engine/storage/volumes/"}
  - {title: "Docker Docs · Docker Engine security", url: "https://docs.docker.com/engine/security/"}
  - {title: "Docker Docs · docker system prune", url: "https://docs.docker.com/reference/cli/docker/system/prune/"}
---

## Before you start

- You need: Docker Engine on Linux (or Docker Desktop) and a user in the `docker` group, or `sudo`.
- Good to know: membership of the `docker` group is equivalent to root on the host. `rm`, `prune` and `down -v` delete containers or data.

## Commands

:::cards
## Containers
docker ps — running containers
docker ps -a — all containers, stopped included
docker run -d --name web -p 8080:80 --restart unless-stopped nginx:1.27 — run in the background, port 8080 on the host
docker stop web — stop (SIGTERM, then SIGKILL after 10 s)
docker start web — start again
docker rm web — remove a stopped container
## Look inside
docker logs -f --tail 100 web — follow the last 100 log lines
docker exec -it web sh — shell inside the container
docker inspect web — full configuration and state (JSON)
docker inspect -f '{{.State.Health.Status}}' web — health check result
docker stats --no-stream — CPU, memory, network per container
docker top web — processes in the container
## Images
docker images — local images
docker pull nginx:1.27 — download an image
docker image history nginx:1.27 — layers and the commands that built them
docker rmi nginx:1.26 — remove an image
docker build -t clx/app:1.0 . — build from the Dockerfile in this folder
## Volumes and networks
docker volume ls — volumes
docker volume inspect app-data — where a volume lives on the host
docker network ls — networks
docker network inspect bridge — containers and IPs on a network
## Compose
docker compose up -d — start the services of compose.yaml
docker compose ps — state of the services
docker compose logs -f app — logs of one service
docker compose pull && docker compose up -d — update to newer images
docker compose down — stop and remove containers (volumes kept)
## Clean-up
docker system df — space used by images, containers, volumes, cache
docker image prune — remove dangling images
docker system prune — remove stopped containers, unused networks, dangling images and build cache
:::

## Small compose file

```yaml extract
services:
  app:
    image: nginx:1.27
    ports:
      - "8080:80"
    volumes:
      - app-data:/usr/share/nginx/html:ro
    restart: unless-stopped
volumes:
  app-data:
```

## Security checks

- Pin image versions (`nginx:1.27`), not `latest`, and update on purpose.
- Do not run containers with `--privileged` or mount `/var/run/docker.sock` unless you know why: both give control of the host.
- Run as a non-root user inside the image (`USER` in the Dockerfile) when the software allows it.
- Publish only the ports you need, and bind admin ports to localhost (`-p 127.0.0.1:9000:9000`).
- Docker publishes ports by editing iptables directly: host firewall rules like UFW may not block them.

## Pitfalls

- Data written inside a container without a volume is lost when the container is removed.
- `docker compose down -v` also deletes the named volumes: the data is gone.
- Logs grow without limit with the default json-file driver unless you set `max-size` in `daemon.json`.

## Related scripts and tools

- Script [clx-docker-report.sh](../scripts/clx-docker-report.html): containers, images, volumes and disk use in one report.
- [Linux essentials](linux-essentials.html) and [Linux server hardening](../harden/linux-hardening.html).
