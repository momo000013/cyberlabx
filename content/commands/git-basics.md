---
title: "Git for admins"
summary: "Git for people who keep scripts and configs, not application code: clone, commit, branch, pull requests, undo mistakes, ignore secrets, tags, and what to do when a password was committed."
tldr: "Keep every script and config in Git: you get history, review and a way back. The daily loop is pull, change, add, commit, push. Never commit secrets; if one slipped in, rotate it first, then clean the history. Use branches and pull requests for anything that runs in production."
verified: 2026-12-22
sources:
  - {title: "Git · Reference documentation", url: "https://git-scm.com/docs"}
  - {title: "Pro Git book", url: "https://git-scm.com/book/en/v2"}
  - {title: "Git · gitignore", url: "https://git-scm.com/docs/gitignore"}
  - {title: "GitHub Docs · Removing sensitive data from a repository", url: "https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository"}
  - {title: "GitHub Docs · About secret scanning", url: "https://docs.github.com/en/code-security/secret-scanning/introduction/about-secret-scanning"}
---

## Before you start

- You need: Git (`winget install Git.Git` on Windows, the `git` package on Linux) and an account on your Git server (GitHub, GitLab, Azure DevOps, Gitea ...).
- Good to know: commands that rewrite history (`reset --hard`, `push --force`, `filter-repo`) can lose work. They are marked in the notes.

## Commands

:::cards
## Set up
git config --global user.name "CLX Admin" — your name in commits
git config --global user.email "clx.admin@cyberlabx.lab" — your e-mail in commits
git config --global init.defaultBranch main — default branch name
git clone https://git.cyberlabx.lab/infra/scripts.git — copy a repository
git init — start a repository in the current folder
## Daily loop
git status — what changed
git pull — get the latest changes
git diff — changes not yet staged
git add Get-ClxReport.ps1 — stage a file
git commit -m "Report: add disk free column" — record the change
git push — send it to the server
## History
git log --oneline --graph -20 — last 20 commits
git log -p -- scripts/Get-ClxReport.ps1 — history of one file with changes
git blame Get-ClxReport.ps1 — who changed each line, and when
git show <commit> — one commit in detail
## Branches
git switch -c fix/disk-report — new branch
git switch main — back to main
git merge fix/disk-report — merge a branch into the current one
git branch -d fix/disk-report — delete a merged branch
## Undo
git restore Get-ClxReport.ps1 — drop local changes to a file (lost)
git restore --staged Get-ClxReport.ps1 — unstage, keep the change
git commit --amend — fix the last commit (before push only)
git revert <commit> — new commit that undoes an old one (safe after push)
git reset --hard origin/main — throw away all local work, match the server (lost)
git stash; git stash pop — put changes aside, then bring them back
## Tags
git tag -a v1.2 -m "Release 1.2" — tag a version
git push --tags — send tags
:::

## Keep secrets out

Create a `.gitignore` at the root before the first commit:

```text extract
*.pfx
*.key
*.pem
*.kdbx
.env
config.local.*
secrets/
```

Scripts read credentials from a vault, the Windows credential store or environment variables, never from a file in the repository.

## If a secret was committed

1. **Rotate the secret first** (new password, new key). Once pushed, assume it is known.
2. Remove it from the current files and commit.
3. Clean the history with `git filter-repo` (or the BFG tool), then force-push and ask everyone to clone again.
4. On GitHub, also ask support to remove cached views if the repository was public.

## Pitfalls

- `git push --force` on a shared branch deletes other people's commits on the server. Use `--force-with-lease` if you must.
- Line endings: set `git config --global core.autocrlf true` on Windows, `input` on Linux, or add a `.gitattributes` file.
- A large binary committed once stays in the history forever and makes every clone heavier.

## Related scripts and tools

- [Credentials in scripts](../harden/script-credentials.html).
- [GitHub links](../links/github.html): repositories worth following.
