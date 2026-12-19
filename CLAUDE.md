# CLAUDE.md

System and home configuration for the user's machines: one flake (flake-parts + import-tree), pinned with
tack. The README describes the repo for people; this file holds the rules for working in it. They override
any skill or plugin default.

## Attribution and comments

1. Commits, PRs, code and docs never mention AI involvement: no `Co-Authored-By`, no "Generated with", no
   session links. `.claude/settings.json` empties the `attribution` settings. This file is the only exception.
2. Don't write explanatory comments. Comments that come with ported or upstream code stay. If code will
   surely be misunderstood, or needs an ad hoc patch, hack or trick to work, draft the comment or the
   approach and ask the user first. The reasoning belongs in the commit message.
3. Commits are signed automatically (SSH key from agenix). Never bypass signing; check that
   `git log --format=%G? -1` prints `G`.

## Git

4. One branch per feature, merged into `main` with `git merge --no-ff` ("Merge branch '<name>'"). Squash
   commits only when they are about the same part of the feature. Subject: short and imperative. Body:
   wrapped prose on what changed and why.
5. Only the user decides when something lands on or is pushed to `main`. Until then work lives on its
   branch and stays runnable from there without checking it out (this builds the branch's last commit):

   ```sh
   nix build "git+file://$HOME/repos/ricoschouten/nix?ref=<branch>#<package>"
   sudo nixos-rebuild test --flake "git+file://$HOME/repos/ricoschouten/nix?ref=<branch>#<host>"
   nix build github:ricoschouten/nix/<branch>#<package>          # pushed branches
   ```

6. Never rewrite or force-push `main` unless asked. Backup branches and stashes may be suggested when they
   help, but don't leave them behind.

## Structure (dendritic pattern)

7. Every `.nix` file under `modules/` is a flake-parts module, imported by import-tree, that defines
   `flake.modules.<class>.<name>` (classes: `nixos`, `darwin`, `homeManager`) and may add `perSystem`
   outputs. Hosts in `modules/hosts/` build `nixosConfigurations`/`darwinConfigurations` from those modules.
   Modules sit in topic folders (`apps`, `dev`, `editor`, `hosts`, `services`, `shell`, `system`, `tui`).
   New files must be `git add`ed before the flake can see them.
8. Keep the `modules/`, `packages/`, `secrets/` layer; don't flatten it. A package owns everything in
   `packages/<name>/`; `modules/packages.nix` makes it `pkgs.<name>` and `.#<name>`. Nothing
   project-specific goes at the root.
9. Runtime data goes in XDG directories, never in the repo: `$XDG_DATA_HOME` (important data),
   `$XDG_STATE_HOME` (logs), `$XDG_CACHE_HOME` (re-downloadable). System services use a `StateDirectory`
   under `/var/lib`.

## Pins, secrets and versions

10. Every input is a tack pin in `.tack/pins.toml` (locked in `pins.lock.json`); there is no `flake.lock`.
    Never run `nix flake update` or `nix flake lock`; use `tack add`, `tack update` or `nixos update`.
    Single files are `--fixed --unpack=file` pins, not `fetchurl` with a hardcoded hash.
11. Secrets are agenix files in `secrets/`, encrypted to one post-quantum age identity. Never decrypt them,
    and put nothing secret in plain text, including public config files.
12. Use the latest versions of tools and libraries. If unsure, ask instead of guessing.

## Quality

13. Format Nix with `nix fmt` (nixfmt). Formatting for other languages is decided per project.
14. Before committing, `nix flake check` must pass: it evaluates `wsl`, `aorus` and, through `checks.mba`,
    `mba` (only evaluated from Linux). Build the packages that changed, and run them when that is the only
    real test.
15. READMEs stay plain and accurate, at the root README's current level of detail. A change updates the
    tables it affects in the same commit (layout, packages, services, pins, secrets, backups).
    Cross-cutting concerns such as backups stay together in the root README. Every package has its own
    README, except `nixos-cli`. WIP branches carry their own README changes. Don't list Claude files there.

## Environment

16. The user tests on the host they are working on: `aorus` (bare metal) or `wsl` (NixOS-WSL).
    `nixos switch` and `nixos-rebuild` need `sudo`, so they are the user's to run; stop at evaluating and
    building.
17. The user edits in VS Code and Neovim with nixd, which reads the flake from `~/repos/ricoschouten/nix`
    itself: nixd won't load a flake through the `/etc/nixos` symlink.

## Branches

- `main`: the hosts (tack pins, wsl, mba, nixd, flake checks), commit signing, minecraft-server, the README
  and these rules.
- `desktop-host`: the `aorus` desktop host, `DEPLOY.md` and `HANDOFF.md`; `aorus` runs from it until it is
  merged.
- `machien-stack`: celld and the machien-stack Worker app, with the client rewritten in Solid.
- `ladybird`: Ladybird on wsl through nix-ld; WIP.
- `mail`: `.local` names (Caddy, Avahi, quick tunnels) with Stalwart and Bulwark; WIP.
- `open-iov`: the `vgpu-rs` package and module; parked, not wired into any host.
- `pack-test`: the hantverk pack with `visual-mods` and `effortless-structure` merged for testing.

## Claude Code setup

`.claude/settings.json` enables hookify and claude-md-management from the official marketplace. The
`.claude/hookify.*.local.md` rules guard rules 1, 3, 4, 5, 6 and 10 and warn on added comments; hookify's
hooks need `python3`, which `modules/shell/claude-code.nix` installs.

Skills are installed with the `skills` CLI (`npx skills add <repo>`), which records them in `skills-lock.json`.
Each lives in `.agents/skills/<name>/`, with `.claude/skills/<name>` as a symlink to it. `dendritic-nix`
describes the pattern in general; where it differs from this repo (wiring, comments in its examples), the
repo and this file win.
