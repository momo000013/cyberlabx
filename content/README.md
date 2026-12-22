# Writing a page

Create `content/<section>/<slug>.md`. The slug must match the one in `plan.yaml`.

## Front matter

```yaml
---
title: "TCP vs UDP"
summary: "One line shown in lists and search."
tldr: "Two lines max, shown at the top of the page."
verified: 2026-12-21          # date the official sources were checked
draft: true                   # optional: page not built
sources:
  - {title: "RFC 9293 · TCP", url: "https://www.rfc-editor.org/rfc/rfc9293"}
---
```

## Page order

1. TL;DR (front matter)
2. Diagram
3. How it works
4. Cheat-sheet cards
5. Pitfalls
6. Related scripts and tools
7. Sources (front matter, rendered automatically)

## Code blocks

Every command block carries a label:

    ```powershell run        -> "Run": a command to execute
    ```powershell extract    -> "Script extract": part of a script
    ```bash danger           -> "Danger": destructive command

## Cheat-sheet cards

    :::cards
    ## Card title
    command one — what it does
    command two — what it does
    ## Next card
    ...
    :::

Cards are numbered automatically. The separator between command and note is ` — ` (em dash with spaces).

## Example names

| Item | Example |
|---|---|
| AD domain | `cyberlabx.lab` |
| Servers | `CLX-DC01`, `CLX-EX01`, `CLX-SQL01`, `CLX-ESX01` |
| Users, groups | `clx.admin`, `GRP-CLX-Admins` |
| E-mail | `user@cyberlabx.lab` |
| IP ranges | `10.10.0.0/16`, `192.0.2.0/24`, `198.51.100.0/24` |

## Checking sources when page fetching is refused

Scheduled runs may not be allowed to fetch web pages. Do not skip the topic for that reason. Use instead:

- WebSearch limited to official domains (for example `rfc-editor.org`, `learn.microsoft.com`, `man7.org`): the result text of the official page counts as reading it.
- For Microsoft topics, the documentation sources on GitHub (organisation `MicrosoftDocs`, through raw.githubusercontent.com) when reachable.

A fact that cannot be confirmed this way is still left out.

## Diagrams

Diagrams are our own SVG files in `site/img/`, generated at build time. Mermaid is **not** rendered.

- `tools/diagrams.py`: sequence diagrams (actors and numbered messages) and simple flows.
- `tools/diagrams_boxes.py`: box-and-arrow diagrams. Add an entry to the `D` dictionary:
  `D["name"] = ("Title", width, height, {id: (x, y, w, h, "Label", "sub label", colour)}, [(from, to, "label", "solid" or "dash", colour)], "optional note")`.
  Colours: `g` green, `b` blue, `o` orange, `r` red, `p` purple, `s` grey. Keep 70 px or more between boxes that carry an arrow label, and labels of 2 or 3 words.
- In the page: `![short description](../img/name.svg)` right after the front matter or under the first heading.
- Run `python3 build.py` (it calls both generators) and look at the result in a browser: no label cut, no arrow hidden.
