---
name: block-flake-lock
enabled: true
event: bash
pattern: nix\s+flake\s+(update|lock)
action: block
---

**This repo has no flake.lock.** Inputs are tack pins in `.tack/pins.toml`. Use `tack add`, `tack update`
or `nixos update` instead.
