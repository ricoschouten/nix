---
name: block-unsigned-commits
enabled: true
event: bash
pattern: --no-gpg-sign|commit\.gpgsign\s*=\s*false
action: block
---

**Unsigned commit.** Every commit in this repo is signed with the SSH key from agenix. Don't bypass
signing; if signing fails, find out why.
