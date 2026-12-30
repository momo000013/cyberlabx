---
title: "SSH hardening"
summary: "Secure OpenSSH servers: keys only, no root login, restricted users, safe reload, drop-in config files and how to verify the effective settings."
tldr: "Install your key first, keep a second session open, then disable passwords and root login, restrict who may log in, and reload. Always check the effective config with sshd -T: files in sshd_config.d/ can override the main file."
verified: 2026-12-21
attack: [T1021.004, T1110, T1098.004]
sources:
  - {title: "man7.org · sshd_config(5)", url: "https://man7.org/linux/man-pages/man5/sshd_config.5.html"}
  - {title: "man7.org · sshd(8)", url: "https://man7.org/linux/man-pages/man8/sshd.8.html"}
  - {title: "man7.org · ssh-keygen(1)", url: "https://man7.org/linux/man-pages/man1/ssh-keygen.1.html"}
  - {title: "ssh-audit", url: "https://github.com/jtesta/ssh-audit"}
---

## Before you start

- You need: Root or `sudo` rights and a second session or console access.
- Good to know: Audit commands only read; editing the configuration and reloading changes who can log in.

<div class="callout warn"><b>Do not lock yourself out.</b> Keep one SSH session open while you change and reload the configuration, and test a new login from a second session before closing the first.</div>

## Step 1: keys first

```bash run
ssh-keygen -t ed25519 -C "clx.admin@CLX-WS01"
ssh-copy-id clx.admin@CLX-SRV01
ssh -i ~/.ssh/id_ed25519 clx.admin@CLX-SRV01
```

On the server: `~/.ssh` must be `700`, `authorized_keys` `600`.

## Step 2: the settings

Put them in a drop-in file, for example `/etc/ssh/sshd_config.d/10-cyberlabx.conf`:

```text extract
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitEmptyPasswords no
PubkeyAuthentication yes
AllowGroups sshusers
MaxAuthTries 3
LoginGraceTime 30
X11Forwarding no
AllowTcpForwarding no
ClientAliveInterval 300
ClientAliveCountMax 2
```

For each keyword, the **first** value sshd reads wins, and files in `sshd_config.d/` are usually included at the top of the main file. That is why a cloud-init file there can re-enable passwords.

## Step 3: check and reload safely

:::cards
## Validate
sudo sshd -t && echo OK — syntax check, nothing printed = fine
sudo sshd -T | grep -Ei 'passwordauth|permitroot|allowgroups' — effective values
## Reload
sudo systemctl reload ssh — Debian / Ubuntu
sudo systemctl reload sshd — RHEL / Rocky
## Test and investigate
ssh -v clx.admin@CLX-SRV01 — verbose login from a second terminal
journalctl -u ssh -n 30 — why a login was refused (sshd on RHEL)
## Audit
ssh-audit CLX-SRV01 — weak algorithms (tool must be installed)
ssh-keygen -lf ~/.ssh/id_ed25519.pub — key fingerprint
:::

Our script checks all of this in one run: [clx-ssh-audit.sh](../scripts/clx-ssh-audit.html).

## Pitfalls

- Moving SSH to another port only reduces log noise. Combine with a firewall allow-list and fail2ban or equivalent.
- Protect private keys with a passphrase and an agent; never copy one key to many admins.
- Remove keys of people who leave: check every `authorized_keys`.
