---
name: warn-added-comments
enabled: true
event: file
action: warn
conditions:
  - field: file_path
    operator: regex_match
    pattern: \.(nix|sh|ts|tsx|tsrx|js)$
  - field: content
    operator: regex_match
    pattern: (^|\n)[ \t]*(#|//)[ \t]|/\*
---

**Comment in the edit.** Don't write explanatory comments in this repo; comments from ported or upstream
code may stay. If the code will surely be misunderstood, or relies on a hack or trick, draft the comment
or the approach and ask the user first.
