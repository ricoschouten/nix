# nix

System and home configuration for my machines, as one flake built with
[flake-parts](https://flake.parts) and pinned with [tack](https://github.com/manic-systems/tack).

| Host | Platform | Built with |
| --- | --- | --- |
| `wsl` | NixOS-WSL, x86_64-linux | NixOS + home-manager |
| `mba` | MacBook Air, aarch64-darwin | nix-darwin + home-manager |

## Layout

| Path | Holds |
| --- | --- |
| `flake.nix` | Entry point: loads the pins from `.tack` and every module under `modules/` |
| `.tack/` | `pins.toml` (what to pin), `pins.lock.json` (locked revisions and hashes), `default.nix` (fetcher) |
| `modules/` | flake-parts modules, one topic per folder: `dev`, `editor`, `hosts`, `services`, `shell`, `system`, `tui` |
| `modules/hosts/` | One file per host, combining the shared `base` modules with host settings |
| `modules/packages.nix` | Overlay that adds every package in `packages/` to `pkgs` and to the flake's `packages` |
| `packages/<name>/` | A package: `package.nix` plus everything it owns (scripts, data) |
| `secrets/` | agenix secrets, encrypted, with their rules in `agenix-rules.nix` |
| `.vscode/` | VS Code settings: nix-ide with nixd, which gets the options of every host from the flake |
| `.github/workflows/` | Releases the hantverk `.mrpack` from `hantverk-v*` tags |

Every `.nix` file under `modules/` is imported automatically by
[import-tree](https://github.com/vic/import-tree); add a file and it is part of the configuration.
Every folder in `packages/` becomes `pkgs.<name>` and `nix build .#<name>`.

| Package | What it is |
| --- | --- |
| `nixos-cli` | The `nixos` command, below |
| `minecraft-server` | The hantverk Fabric server, its packwiz pack, and a dashboard, RCON console and log viewer for it; see [its README](packages/minecraft-server/pack/README.md) |
| `celld` | Release binary of [celld](https://github.com/denoland/celld), pinned with tack (with esbuild on `PATH`) and an example Worker project |
| `machien-stack` | An Effect and Solid (TSRX) Worker project for celld, built with Vite+ on Bun; see [its README](packages/machien-stack/README.md) |

## Location

The repo lives in `~/repos/ricoschouten/nix`. On `wsl`, `/etc/nixos` is a symlink to it
(a tmpfiles rule in `modules/hosts/wsl.nix`), so `nixos-rebuild` and the `nixos` command find it there.

## Daily use

On NixOS, the `nixos` command wraps the usual steps:

```sh
nixos switch             # rebuild and switch
nixos test | boot        # activate without making it the boot default, or the other way round
nixos build              # build and show what would change (nvd)
nixos update [pin...]    # update tack pins (all, or the pins and groups named), then show what would change
nixos look [pin...]      # show upstream changes without updating
nixos rollback           # back to the previous generation
nixos clean [age]        # delete generations older than age (default 7d) and collect garbage
nixos repl | edit | cd   # nix repl on this config, open it in $EDITOR, print its path
```

On the Mac: `sudo darwin-rebuild switch --flake .#mba` from the repo.

Format with `nix fmt`.

## Services

`wsl` runs these system services on loopback ports. With WSL's mirrored networking, Windows reaches
them at the same `localhost` address.

| Address | Service | Module |
| --- | --- | --- |
| `http://localhost:8482` | [celld](https://github.com/denoland/celld) running the guestbook Worker in `packages/celld/example` | `modules/services/celld.nix` |
| `http://localhost:8483` | `packages/machien-stack` on celld | `modules/services/machien-stack.nix` |

celld runs `celld dev` on a copy of the example in `/var/lib/celld/example`, with its state in
`.celld/dev` there; a switch copies the project again and restarts it. To try a change before switching:
`celld dev packages/celld/example` (state goes in the project's `.celld/`, which git ignores).
machien-stack runs the same way from the built package, in `/var/lib/machien-stack/app`.

## Pins

`.tack/pins.toml` lists every input. Groups (`system`, `hosts`, `shell`, `tui`, `editor`) can be updated
together with `nixos update <group>`. Besides flakes, tack pins single files: the packwiz installer jars
and the celld release binaries are `--fixed --unpack=file` pins, so they update and lock like everything else.

```sh
tack add <name> <url>             # add a pin, then use it as inputs.<name>
tack update [pin...]              # same as nixos update, without the diff
tack undo                         # revert the last tack edit
```

## Secrets

Secrets are encrypted with [agenix](https://github.com/ryantm/agenix) to one post-quantum age identity,
`~/.config/age/keys.txt`, which every host has. home-manager decrypts them at activation into
`/run/user/<uid>/agenix/`, and links them where they are used (the git signing key to `~/.ssh/git-signing-key`).

To add or edit a secret, list it in `secrets/agenix-rules.nix`, then:

```sh
cd secrets
RULES=./agenix-rules.nix agenix -e <name>.age
```

## Backups

| Path | Back up? | Why |
| --- | --- | --- |
| `~/.config/age/keys.txt` | **Yes, offline** (password manager or similar) | The only key that decrypts `secrets/*.age`. Without it on any host, every secret has to be replaced and re-encrypted, and the signing key re-uploaded to GitHub. |
| This repo | GitHub is the backup | Push after committing. |
| `secrets/*.age`, `secrets/*.pub` | No | In the repo. |
| `~/.ssh/git-signing-key` | No | Decrypted again at every activation. |
| Minecraft server data | See [its README](packages/minecraft-server/pack/README.md#backups) | World and settings live outside the repo. |
| `/var/lib/celld` | Optional | The example's durable state. |
| `/var/lib/machien-stack` | Optional | The counters' durable state. |
