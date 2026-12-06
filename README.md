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

`wsl` runs these system services, each behind Caddy on port 80 under a `.local` name.
Avahi publishes the names over mDNS with the host's LAN address, so Windows and other
devices on the network resolve them; inside WSL they resolve to `127.0.0.1` through `/etc/hosts`.

| Address | Service | Module |
| --- | --- | --- |
| `http://stalwart.local` | [Stalwart](https://stalw.art) mail server: web admin and JMAP. SMTP on 25 and 587, IMAPS on 993 | `modules/services/mail.nix` |
| `http://bulwark.local` | [Bulwark](https://bulwarkmail.org) webmail. Stalwart's JMAP (`/.well-known/jmap`, `/jmap/*`) is served on the same address | `modules/services/mail.nix` |

Add a name with `services.local-names.<name>.port = <loopback port>;`, and send some paths elsewhere with
`.paths."/path/*" = <port>;` (`modules/services/local-names.nix`). Caddy sets `X-Forwarded-For` itself and
drops `Forwarded`, so clients can't choose the IP a service sees.

Stalwart's `admin` password is generated on first start: `sudo cat /var/lib/stalwart/admin-password`.
Create a domain and accounts in the web admin, then sign in to Bulwark with the account name (not the address).
Use a real top-level domain: Stalwart won't make a sending identity for addresses like `x@example.test`.
On `http://bulwark.local` a page reload signs you out: Bulwark restores sessions only from secure origins
(it needs the browser's `Sec-Fetch-*` headers, which aren't sent over plain HTTP). Through a tunnel it stays signed in.

### From the LAN

WSL in mirrored networking blocks inbound LAN traffic except mDNS, and NixOS-WSL disables the NixOS
firewall, so Windows alone decides what is reachable. To reach the services from Windows or other devices,
allow the ports once in an elevated PowerShell (drop 25, 587 and 993 if you don't need mail clients):

```powershell
New-NetFirewallHyperVRule -Name WSL-Local-Services -DisplayName "WSL .local services" -Direction Inbound `
  -VMCreatorId '{40E0AC32-46A5-438A-A0B2-2B479E8F2E90}' -Protocol TCP -LocalPorts 80,25,587,993 -Action Allow
```

### From anywhere

Every name can also be reached through a Cloudflare quick tunnel, started on demand:

```sh
local-tunnels up        # start the tunnels and print their https://*.trycloudflare.com URLs
local-tunnels status    # print the current URLs
local-tunnels down      # stop them
local-tunnels restart   # new URLs
```

The URLs are random, change on every start, and are public: anyone with one reaches the app,
including Stalwart's admin login. Stop the tunnels when you're done.
On Bulwark's login page, set the JMAP server to the Bulwark tunnel URL itself (the default,
`http://bulwark.local`, only works at home). Quick tunnels don't carry Server-Sent Events, so Bulwark
falls back to polling for new mail.

## Pins

`.tack/pins.toml` lists every input. Groups (`system`, `hosts`, `services`, `shell`, `tui`, `editor`) can be updated
together with `nixos update <group>`. Besides flakes, tack pins single files: the packwiz installer jars
are `--fixed --unpack=file` pins, so they update and lock like everything else.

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
| `/var/lib/stalwart` | **Yes** | Mailboxes, accounts and settings (RocksDB), and the admin password. |
| `/var/lib/bulwark-secrets` | No | Bulwark's session secret, regenerated if missing (which signs everyone out). |
