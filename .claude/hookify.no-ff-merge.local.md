---
name: warn-merge-without-no-ff
enabled: true
event: bash
action: warn
conditions:
  - field: command
    operator: regex_match
    pattern: git\s+merge\s
  - field: command
    operator: not_contains
    pattern: --no-ff
---

**Merge without --no-ff.** Features are merged into `main` with `git merge --no-ff` ("Merge branch
'<name>'"), and only when the user decides. Merges that don't land a feature, like `--abort`, are fine.
