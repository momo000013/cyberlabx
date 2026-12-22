---
title: "Linux services and logs"
summary: "Manage services with systemctl, read logs with journalctl and /var/log, schedule with timers and cron, and keep logs under control with logrotate."
tldr: "systemctl starts, stops, enables and inspects services; journalctl reads the systemd journal with filters by unit, time and priority; classic text logs live in /var/log; timers replace cron for many jobs; logrotate keeps files from filling the disk."
verified: 2026-12-21
sources:
  - {title: "man7.org · systemctl(1)", url: "https://man7.org/linux/man-pages/man1/systemctl.1.html"}
  - {title: "man7.org · journalctl(1)", url: "https://man7.org/linux/man-pages/man1/journalctl.1.html"}
  - {title: "man7.org · systemd.timer(5)", url: "https://man7.org/linux/man-pages/man5/systemd.timer.5.html"}
  - {title: "man7.org · crontab(5)", url: "https://man7.org/linux/man-pages/man5/crontab.5.html"}
---

## Before you start

- You need: A distribution that uses systemd; `sudo` to manage services and read all logs.
- Good to know: `status` and `journalctl` only read; `start`, `stop`, `enable` and scheduling change the system.

:::cards
## Services
systemctl status nginx — state, last log lines
systemctl start / stop / restart nginx — control now
systemctl enable --now nginx — start now and at boot
systemctl disable --now nginx — stop now and at boot
systemctl list-units --type=service --state=running — running services
systemctl list-units --failed — failed units
## Journal
journalctl -u nginx -f — follow one service live
journalctl -u nginx --since "1 hour ago" — last hour of one service
journalctl -p err -b — errors since last boot
journalctl -k — kernel messages
journalctl --disk-usage — space used by the journal
## Text logs
tail -f /var/log/syslog — Debian / Ubuntu system log
tail -f /var/log/messages — RHEL / Rocky system log
grep "Failed password" /var/log/auth.log — failed SSH logins (Debian/Ubuntu; /var/log/secure on RHEL)
## Scheduling
systemctl list-timers — systemd timers and next run
crontab -l — current user's cron jobs
ls /etc/cron.d /etc/cron.daily — system cron jobs
:::

## Where logs live

| File | Content |
|---|---|
| `/var/log/syslog` or `/var/log/messages` | General system log |
| `/var/log/auth.log` or `/var/log/secure` | Logins, sudo, SSH |
| `/var/log/kern.log` | Kernel (Debian/Ubuntu) |
| `/var/log/<app>/` | Application logs (nginx, apache2, mysql…) |

## Keep logs under control

```text extract
# /etc/logrotate.d/myapp
/var/log/myapp/*.log {
    weekly
    rotate 8
    compress
    missingok
    notifempty
}
```

```bash run
sudo logrotate -d /etc/logrotate.d/myapp
```

`-d` is a dry run: it shows what would happen without rotating anything.

## Pitfalls

- The journal may be **volatile** (lost at reboot) on some systems. Make it persistent by creating `/var/log/journal` or setting `Storage=persistent` in `journald.conf`.
- Forward logs to a central syslog or SIEM: an attacker with root can delete local logs.

Related: [Linux essentials](linux-essentials.html)
