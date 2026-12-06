---
name: warn-push-main
enabled: true
event: bash
pattern: git\s+push\b[^\n]*(\bmain\b|--force|\s-f\b)
action: warn
---

**Pushing main, or force-pushing.** Only the user decides when something lands on or is pushed to `main`,
and `main` is never rewritten or force-pushed unless they asked. Go ahead only if they asked for exactly
this in the current conversation.
