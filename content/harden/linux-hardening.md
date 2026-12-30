---
title: "Linux server hardening"
summary: "Practical hardening of a Debian, Ubuntu or RHEL-family server: updates, accounts and sudo, SSH, firewall, services, file permissions, kernel settings, logging and audit, and how to check it with Lynis or OpenSCAP."
tldr: "Patch automatically, remove what you do not use, log in with SSH keys only, filter traffic with nftables (ufw or firewalld), give sudo to named people, and send logs off the box. Then measure with Lynis or an OpenSCAP CIS profile and fix the findings that matter."
verified: 2026-12-22
attack: [T1548.003, T1021.004, T1053.003]
sources:
  - {title: "CIS Benchmarks (Ubuntu, Debian, RHEL)", url: "https://www.cisecurity.org/cis-benchmarks"}
  - {title: "Ubuntu Server docs · Automatic updates", url: "https://documentation.ubuntu.com/server/how-to/software/automatic-updates/"}
  - {title: "Red Hat · Security hardening (RHEL 9)", url: "https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/9/html/security_hardening/index"}
  - {title: "Lynis (CISOfy)", url: "https://github.com/CISOfy/lynis"}
  - {title: "OpenSCAP", url: "https://www.open-scap.org/"}
---

## Before you start

- You need: root or sudo, and a second session or console access before you change SSH or the firewall.
- Good to know: checks only read. SSH, firewall and PAM changes can lock you out: keep a session open until you tested a new login.

## Checklist

| Area | Action | Command or file |
|---|---|---|
| Updates | Security updates applied automatically | `unattended-upgrades` (Debian, Ubuntu), `dnf-automatic` (RHEL family) |
| Packages | Remove what is not needed | `apt list --installed`, `dnf list installed` |
| Services | Only needed services listen | `ss -tulpn`, `systemctl list-unit-files --state=enabled` |
| Accounts | No shared accounts, no empty passwords, root login disabled | `awk -F: '($2==""){print $1}' /etc/shadow` |
| sudo | Named users or groups, no `NOPASSWD: ALL` | `visudo`, `/etc/sudoers.d/` |
| SSH | Keys only, no root login, current algorithms | See [SSH hardening](ssh-hardening.html) |
| Firewall | Default deny inbound, allow only needed ports | `ufw` or `firewall-cmd` |
| Time | NTP synchronised (logs and Kerberos depend on it) | `timedatectl` |
| Logs | Persistent journal, forwarded to a SIEM | `/etc/systemd/journald.conf`, rsyslog |
| Audit | auditd rules for identity files, sudo, kernel modules | `auditctl -l` |
| Mandatory access control | AppArmor (Ubuntu, Debian) or SELinux (RHEL) enforcing | `aa-status`, `getenforce` |

## Commands

:::cards
## Look
ss -tulpn — listening ports with the owning process
systemctl list-units --type=service --state=running — running services
last -n 20 — last logins
lastb -n 20 — last failed logins (root)
journalctl -u ssh --since today — SSH log of today (sshd on RHEL)
## Firewall (ufw)
ufw default deny incoming — block inbound by default
ufw allow from 10.10.0.0/16 to any port 22 proto tcp — SSH only from admin networks
ufw enable — turn it on
ufw status verbose — rules and state
## Firewall (firewalld)
firewall-cmd --list-all — active zone and rules
firewall-cmd --permanent --add-rich-rule='rule family=ipv4 source address=10.10.0.0/16 service name=ssh accept' — SSH from admin networks
firewall-cmd --reload — apply
## Measure
lynis audit system — hardening score and suggestions
oscap xccdf eval --profile xccdf_org.ssgproject.content_profile_cis --report report.html /usr/share/xml/scap/ssg/content/ssg-rhel9-ds.xml — CIS profile check on RHEL 9
:::

## Kernel settings worth setting

```text extract
# /etc/sysctl.d/90-hardening.conf
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.all.rp_filter = 1
net.ipv4.tcp_syncookies = 1
kernel.kptr_restrict = 2
kernel.dmesg_restrict = 1
fs.protected_hardlinks = 1
fs.protected_symlinks = 1
```

Apply with `sysctl --system`. Do not disable IP forwarding on routers, VPN servers or container hosts that need it.

## Pitfalls

- Docker writes its own iptables rules: published container ports can bypass ufw.
- Turning SELinux off to make an application work removes a strong layer. Use `audit2allow` or the correct context instead.
- A CIS level 2 profile applied blindly can break applications. Start with level 1 and test.

## Related scripts and tools

- Script [clx-linux-sysinfo.sh](../scripts/clx-linux-sysinfo.html): system, users, ports and updates in one report.
- [SSH hardening](ssh-hardening.html), [Linux essentials](../commands/linux-essentials.html) and [Linux services and logs](../commands/linux-services-logs.html).
