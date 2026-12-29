---
title: "PCAP and log exercises with answers"
summary: "Three practice cases with files to download - a beacon and a DNS tunnel, a port scan and a stolen FTP password, and a password spray in Windows logs. Answers included."
tldr: "Download a file, answer the questions with Wireshark or a spreadsheet, then open the answers. All traffic, names and accounts are synthetic: no malware, no real person, no real company."
verified: 2026-12-29
sources:
  - {title: "Wireshark User's Guide", url: "https://www.wireshark.org/docs/wsug_html_chunked/"}
  - {title: "Wireshark display filters", url: "https://www.wireshark.org/docs/man-pages/wireshark-filter.html"}
  - {title: "MITRE ATT&CK · T1110.003 Password Spraying", url: "https://attack.mitre.org/techniques/T1110/003/"}
  - {title: "MITRE ATT&CK · T1071.004 DNS", url: "https://attack.mitre.org/techniques/T1071/004/"}
---

## Before you start

You need [Wireshark](https://www.wireshark.org/) for cases 1 and 2, and a spreadsheet or your SIEM for case 3. The files contain no malware. Commands for the terminal are on the [tshark and tcpdump page](../commands/tshark-tcpdump.html).

| Case | File | Level | Time |
|---|---|---|---|
| 1. The quiet PC | [exercise-1-beacon.pcap](../exercises/exercise-1-beacon.pcap) | Medium | 30 min |
| 2. The curious neighbour | [exercise-2-scan-ftp.pcap](../exercises/exercise-2-scan-ftp.pcap) | Easy | 20 min |
| 3. One password, thirty accounts | [exercise-3-logons.csv](../exercises/exercise-3-logons.csv) | Medium | 30 min |

## Case 1: the quiet PC

One hour of traffic from four office PCs. The help desk sees nothing wrong. One PC is under someone else's control.

1. Which PC talks to the same outside address at regular intervals?
2. What is the address, and how long is the interval?
3. What in the web request does not look like a browser?
4. The same PC also sends data another way. Which protocol, and towards which domain?

<details><summary>Answers</summary>
<ol>
<li><code>10.10.20.21</code>. In Statistics, Conversations, IPv4, sort by packets.</li>
<li><code>198.51.100.23</code>, about every 60 seconds, 50 times. Filter: <code>ip.dst == 198.51.100.23 &amp;&amp; http.request</code>.</li>
<li>The user agent is <code>WinUpdate/1.0</code>, and each POST to <code>/api/status</code> sends the computer name.</li>
<li>DNS. 40 TXT queries with long random names under <code>t.files-sync.example</code>. Filter: <code>dns.qry.type == 16</code>.</li>
</ol>
<p>What to do in real life: isolate the PC from the network without switching it off, block both destinations, look for the same user agent on other PCs.</p>
</details>

## Case 2: the curious neighbour

1. Which address scans, and which one is scanned?
2. Which ports are open?
3. Which account is attacked, and which password works?
4. Which file is taken?

<details><summary>Answers</summary>
<ol>
<li><code>10.10.30.50</code> scans <code>10.10.10.15</code>. Filter: <code>tcp.flags.syn == 1 &amp;&amp; tcp.flags.ack == 0</code>.</li>
<li>21, 80 and 445. Filter: <code>tcp.flags.syn == 1 &amp;&amp; tcp.flags.ack == 1</code>.</li>
<li><code>svc-backup</code>. Seven passwords fail, the eighth, <code>Backup2026!</code>, works. Filter: <code>ftp.request.command == "PASS" || ftp.response.code == 230</code>.</li>
<li><code>hr-export.zip</code>, 48,211 bytes according to the server. Filter: <code>ftp.request.command == "RETR"</code>.</li>
</ol>
<p>The lesson: FTP shows passwords to anyone who can read the network. Replace it with SFTP, and give service accounts long random passwords.</p>
</details>

## Case 3: one password, thirty accounts

Security events of a domain controller, 14 December 2026. The [event ID decoder](../tools/event-id-decoder.html) helps.

1. Which computer tries many accounts in a short time, and when does it start?
2. Which account falls?
3. What does the attacker do next, in order?
4. Why would an alert on "five failures for one account" stay silent?

<details><summary>Answers</summary>
<ol>
<li><code>CLX-WS07</code>, from 09:12:00 UTC: 30 accounts in two minutes. Group the 4625 events by source host, not by account.</li>
<li><code>user17</code>, at 09:13:04 UTC, the only 4624 in the series.</li>
<li>4672: privileged session. 4720: creates <code>svc-print2</code>. 4728: adds it to Domain Admins. 4624 type 10: opens a remote desktop session with it. 1102: clears the audit log.</li>
<li>Each account fails only once. Alert on the number of different accounts per source instead.</li>
</ol>
<p>What to do in real life: disable both accounts, isolate <code>CLX-WS07</code>, and work from the copy of the logs in your SIEM, because the local log was cleared. A new Domain Admin means the whole domain must be checked.</p>
</details>
