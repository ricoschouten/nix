---
name: block-ai-attribution
enabled: true
event: bash
pattern: git\s+(commit|tag|merge)[\s\S]*(co-authored-by|generated with|claude\.(ai|com)/code|noreply@anthropic)
action: block
---

**AI attribution in a git message.** This repo's commits, tags and merges never mention AI involvement:
no `Co-Authored-By`, no "Generated with", no session links. Write the message as the user.
