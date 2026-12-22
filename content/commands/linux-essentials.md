---
title: "Linux essentials"
summary: "The filesystem layout, permissions, and the everyday commands for files, users, processes, packages, network, services and logs."
tldr: "Everything is a file under /. Config lives in /etc, logs in /var/log or the journal, homes in /home. Check permissions with ls -l, manage services with systemctl, read logs with journalctl, and use sudo instead of logging in as root."
verified: 2026-12-21
sources:
  - {title: "Filesystem Hierarchy Standard 3.0", url: "https://refspecs.linuxfoundation.org/FHS_3.0/fhs/index.html"}
  - {title: "man7.org · Linux man pages", url: "https://man7.org/linux/man-pages/"}
  - {title: "man7.org · systemctl(1)", url: "https://man7.org/linux/man-pages/man1/systemctl.1.html"}
  - {title: "man7.org · journalctl(1)", url: "https://man7.org/linux/man-pages/man1/journalctl.1.html"}
---

## Before you start

- You need: A shell account; `sudo` for system files, users, packages and services.
- Good to know: Listing and reading commands are safe; `rm`, `chmod`, `chown`, user and package commands change the system. Package commands differ between distributions.

## Filesystem layout

| Path | Content |
|---|---|
| `/etc` | System configuration |
| `/var/log` | Log files |
| `/home` | User home directories (`/root` for root) |
| `/tmp` | Temporary files, often cleared at boot |
| `/usr/bin`, `/usr/sbin` | Programs |
| `/opt` | Third-party software |
| `/proc`, `/sys` | Live kernel and hardware information (virtual) |
| `/mnt`, `/media` | Mount points |

## Permissions

`-rwxr-x--- 1 clx clxadm 4096 script.sh` = owner **rwx**, group **r-x**, others **---**.

| Number | Meaning |
|---|---|
| 7 | rwx |
| 6 | rw- |
| 5 | r-x |
| 4 | r-- |

`chmod 750 script.sh`, `chmod 600 ~/.ssh/id_ed25519`, `chown clx:clxadm file`.

:::cards
## Files
ls -lah — list with permissions, hidden files, sizes
find /var/log -name "*.log" -mtime -1 — files changed in the last day
grep -ri "error" /var/log/nginx/ — search text recursively
tail -f /var/log/syslog — follow a log
du -sh /var/* | sort -h — what takes space
df -h — free space per filesystem
## Users
id — who am I, groups
sudo -l — what may I run with sudo
useradd -m -s /bin/bash clx.user — create a user with home
passwd clx.user — set password
usermod -aG sudo clx.user — add to a group (Debian/Ubuntu admin group)
last -i | head — recent logins
## Processes
ps aux --sort=-%cpu | head — top CPU consumers
top / htop — live view
kill -15 1234 — ask process 1234 to stop (-9 forces)
## Packages
apt update && apt upgrade — Debian / Ubuntu
dnf upgrade — RHEL / Rocky / Fedora
apt list --installed | grep openssh — is it installed
## Network
ip a — addresses
ip route — routes
ss -tulpn — listening ports with process
curl -I https://www.example.com — HTTP headers
dig example.com +short — DNS lookup
## Services and logs
systemctl status ssh — state of a service (sshd on RHEL)
systemctl restart ssh — restart it
systemctl list-units --failed — failed services
journalctl -u ssh -n 50 — last 50 lines of a service
journalctl -p err -b — errors since boot
:::

## Pitfalls

- Do not work as root all day: use `sudo` for single commands so actions are logged.
- `rm -rf` has no recycle bin. Double-check paths, especially with variables (`rm -rf "$DIR/"` with an empty `$DIR` = `rm -rf /`).
- Service names differ by distribution: `ssh` on Debian/Ubuntu, `sshd` on RHEL.

Related: [clx-ssh-audit.sh](../scripts/clx-ssh-audit.html) · [clx-listening-ports.sh](../scripts/clx-listening-ports.html)
