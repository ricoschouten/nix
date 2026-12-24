# hantverk

A Fabric modpack for Minecraft 26.3, managed with [packwiz](https://github.com/packwiz/packwiz).
Every mod is pinned by URL and hash, so a given commit always produces the same pack.

## Mods

Performance first, then visuals that only the Java client sees. Every mod is pinned in `mods/`, resource packs in
`resourcepacks/` and shader packs in `shaderpacks/`.

| Mod | Side | Purpose |
|---|---|---|
| Sodium | client | Rendering engine rewrite |
| ImmediatelyFast | client | Faster immediate-mode rendering (HUD, text, entities) |
| Entity Culling | client | Skips rendering hidden entities and block entities |
| Optimized Block Entities | client | Draws idle chests, signs, beds and other block entities with the terrain |
| More Culling | client | Extra block and face culling |
| Dynamic FPS | client | Lowers FPS when the game is unfocused or idle |
| Punchy! Moves | client | Third-person animations, emotes and an adjustable third-person camera |
| Fluid & Foolish | client (resource pack) | The animations Punchy! Moves plays; enable it under Options → Resource Packs |
| Punchy! | client | First-person animations and visible hands with held items |
| 3D Skin Layers | client | Renders the outer skin layer in 3D |
| Wavey Capes | client | Capes move like cloth |
| Elytra Physics | client | A worn elytra sways like a cape |
| Wakes | client | Splashes and wakes when moving through water |
| Soft Imprints | client | Trails left in snow and other soft blocks |
| FootprintParticle | client | Mobs and players leave footprints |
| Fancy World Animations | client | Smooth doors, trapdoors, levers and buttons, and swinging lanterns |
| Iris | client | Shader loader; does nothing until you pick a shader pack |
| Super Duper Vanilla, Potato Shaders, Vanilla Plus Shader | client (shader packs) | Shaders to try; pick one under Options → Video Settings → Shader Packs |
| LambDynamicLights | client | Held torches and glowing items light the surroundings |
| Sodium Shadowy Path Blocks | client | Vanilla smooth lighting on paths and other non-full blocks |
| Continuity, Fusion | client | Connected textures, in the OptiFine and Fusion formats |
| Entity Texture Features, Entity Model Features | client | Emissive, random and custom mob textures and models from resource packs |
| Animatica Refabricated, CIT Resewn Continuation, OptiGUI, Polytone, Skyboxify | client | Animated textures, custom item textures, container screens, colours and skies from resource packs |
| Armor Trim Item Fix | client | Trimmed armour shows its trim on the item icon |
| BetterGrassify | client | Grass sides take the top texture |
| Optimized Bushy Leaves | client (resource pack) | Fuller, bushier leaves on the outside of trees; More Culling skips the rest |
| Dense Flowers | client | Flower fields look denser |
| Better Animations Collection | client | Subtle mob animations |
| Countered's Smooth Steps | client | Smooths the camera on stairs and slabs |
| Arrow In The Knee | client | Stuck arrows show on every mob |
| Elytra Contrails | client | Wingtip trails when gliding |
| Particle Rain | client | Rain, snow and sandstorms as particles |
| Better Clouds, Smooth Skies | client | Volumetric clouds; smooth sky colours at long render distances |
| Particular Reforged | client | Ambient effects: fireflies, waterfall spray, falling leaves, cold breath, cave dust |
| Visuality, Particle Effects, Particle Tweaks | client | Extra hit and environment particles, a particle per status effect, particles that fade in and out |
| Ripple, Windy, Better Smoke | client | Particles react to movement; wind gusts; reworked campfire smoke |
| Explosive Enhancement | client | Better-looking explosions |
| Enchanted Fishing Line, LeadPhysics | client | Fishing lines and leads bend and swing |
| Tightfire | client | Fire sits flush against slabs and fences |
| A Good Place | client | A short animation when placing blocks |
| EaseGUI, Smooth Swapping, Smooth Scrolling, Chat Animation, Immersive Hotbar | client | Animated screens, inventory moves, scrolling, chat and hotbar |
| Spatial GUI | client | Inventories and containers open as a 3D panel in the world |
| Immersive Interfaces | client (resource pack) | Hand-drawn inventory and container screens |
| Fancy Toasts | client | Reworked advancement pop-ups |
| Item Highlighter | client | Marks newly picked-up items |
| Chat Heads | client | Player faces next to chat messages |
| Controlify | client | Controller support: every screen works with a gamepad, with vibration, gyro and an on-screen keyboard |
| Splitscreen Support | client | F11 cycles the window through half- and quarter-screen positions, for running one instance per player side by side |
| Mod Menu, Sodium Extra, Xander's Sodium Options | client | Settings screens for all of the above, with the video settings in vanilla style |
| YACL, MidnightLib, Architectury, Puzzles Lib, Forge Config API Port, Fabric Language Kotlin, FrozenLib, BaguetteLib, Iceberg, Text Placeholder API | client | Libraries for the client mods |
| Distant Horizons | both | Far render distance via LODs; the server can pre-generate and send LODs to players |
| Lithium | both | Game logic, AI, and tick optimizations |
| C2ME | both | Parallel chunk generation, loading, and saving |
| ScalableLux | both | Fast, multithreaded lighting engine |
| FerriteCore | both | Reduces memory usage |
| Krypton | both | Network stack optimizations |
| Geyser | server | Lets Bedrock Edition clients join (UDP port 19132) |
| Floodgate | server | Bedrock players join with their Xbox account, no Java account needed |
| Effortless Structure | both | Build modes (lines, walls, circles, spheres), mirror and repeat patterns, and a clipboard, for Java players with the pack; adds no items or blocks, so Bedrock players see nothing different |
| WorldEdit | both | In-game map editor (`//wand`, `//set`, `//copy`…); ops only; Bedrock-safe (no custom items) |
| Universal Graves | server | Items go into a grave where you die instead of scattering; vanilla blocks and holograms, Bedrock-safe |
| Polymer | server | Library for Universal Graves |
| spark | both | Profiler: `/spark profiler` to find lag |
| Fabric API, Cloth Config | both | Libraries |
| MCXboxBroadcast | server (Geyser extension) | Lists the server on Xbox Live so console players can join; see below |

Bedrock players connect to the server's address on **UDP port 19132**. Open or forward that port next to TCP 25565.
Geyser's config is managed in `config/Geyser-Fabric/config.yml` (`auth-type: floodgate`).
Floodgate's `key.pem` is generated per server in `~/.local/share/minecraft-server/config/floodgate/`. Never commit it.

Resource packs are installed but not switched on: enable Fluid & Foolish, Optimized Bushy Leaves and Immersive
Interfaces under Options → Resource Packs. An update that renames a pack's file switches it off again.

YACL is pinned to 3.9.7, because Xander's Sodium Options 3.6.0 can't open the video settings with 3.9.12.

Not yet included: ModernFix (no 26.3 release yet), and Chunks Fade In (3.0.30 breaks the terrain shader of Distant
Horizons 3.5.0).

## Install (players)

In Prism Launcher choose **Add Instance → Import** and paste:

```
https://github.com/ricoschouten/nix/releases/latest/download/hantverk.mrpack
```

## Console players (Switch, Xbox, PlayStation)

Consoles can't add a server address, so they join through a friend instead. The
[MCXboxBroadcast](https://github.com/MCXboxBroadcast/Broadcaster) Geyser extension
(`config/Geyser-Fabric/extensions/`) signs in to a Microsoft account and lists the server as that
account's joinable game.

Players:

1. Sign in to a Microsoft account in Minecraft.
2. **Play → Friends → Add Friend → Find Cross-Platform Friends**, search for the server's gamertag and add it.
3. The server shows up under **Joinable Cross-Platform Friends** on the Friends tab.

Server owner, once per data folder:

1. Start the server. The console prints
   `To sign in, use a web browser to open the page https://www.microsoft.com/link and enter the code …`.
2. Open the link and sign in with a **spare** Microsoft account. It becomes the server's public identity,
   and its gamertag is what players add. The console logs it: `Xbox Signed in as <gamertag>`.
3. The login is saved in `config/Geyser-Fabric/extensions/mcxboxbroadcast/cache.json` in the data folder
   and reused on every start. The extension accepts friend requests by itself.

Joins arrive over NetherNet (`transport: nethernet` in Geyser's config). On NixOS, the server's start
script provides the OpenSSL 3 and libgcc_s libraries that NetherNet's native WebRTC library needs.

## Setup

Tools come from the Nix flake at the root of this repo, with versions pinned by tack in `.tack/pins.lock.json`.
Run packwiz from this folder:

```sh
nix develop           # shell with packwiz on PATH
tack update           # deliberately bump the toolchain
```

## Common tasks

```sh
packwiz modrinth add <slug>     # add a mod from Modrinth
packwiz curseforge add <slug>   # add a mod from CurseForge
packwiz remove <name>
packwiz update --all            # upgrade mods (review the diff before committing)
packwiz refresh                 # rebuild index.toml after editing files in config/
packwiz modrinth export         # build a .mrpack for Prism Launcher / Modrinth App
```

Mod configs go in `config/`. Run `packwiz refresh` afterwards so they get indexed.

## Testing

Client: export the pack and import the `.mrpack` into Prism Launcher.

```sh
nix develop -c packwiz modrinth export
```

Server: run a local Fabric server built with [nix-minecraft](https://github.com/Infinidoge/nix-minecraft):

```sh
nix run .#minecraft-server             # defaults to -Xms4G -Xmx4G
nix run .#minecraft-server -- -Xmx8G   # custom JVM args
```

It reads the Minecraft and Fabric versions from `pack.toml`, builds this pack into the Nix store, and syncs it
with packwiz-installer (server-side mods only). Then it starts the server on port 25565, from any directory.
Running it accepts the Minecraft EULA (https://aka.ms/MinecraftEULA) by writing `eula.txt`.

Its files follow the XDG base directories:

| Path | Holds |
| --- | --- |
| `$XDG_DATA_HOME/minecraft-server` (`~/.local/share/…`) | World, configs, mods, whitelist, Floodgate key, Xbox login. The server runs here. |
| `$XDG_STATE_HOME/minecraft-server` (`~/.local/state/…`) | `logs/`, `crash-reports/`, `packwiz-installer.log` |
| `$XDG_CACHE_HOME/minecraft-server` (`~/.cache/…`) | `libraries/`, `versions/`, `.fabric/`; safe to delete |

The state and cache folders are linked into the data folder, where Minecraft expects them.

The console shows Minecraft itself (start-up, joins, chat, commands), Geyser and Floodgate, and warnings or errors
from everything else. `logs/latest.log` keeps every line, with the name of the logger that wrote it.
The filters live in `packages/minecraft-server/log4j2.xml`.

Server-only files live in `server/` (e.g. `whitelist.json`, `ops.json`, `server.properties`).
They're copied over the data folder on every start, so the repo is the source of truth. Changes made in-game,
such as `/whitelist add`, are overwritten on the next start unless you copy them back into `server/` and commit.
This folder is public, so anything in it (player names and UUIDs) is visible to anyone.

## Server tools

The package ships four commands, installed on the `wsl` host:

| Command | What it does |
| --- | --- |
| `minecraft-server` | Starts the server, as above |
| `minecraft-dashboard` | A live tuios dashboard: status, players, tick time, memory, uptime, recent joins, chat and warnings, and buttons to save, list players, stop or start the server, or run any command. Run it in a tuios pane; it opens the dashboard in a pane of its own. |
| `minecraft-rcon` | An interactive server console over RCON, with command history and colours. `minecraft-rcon -c list` runs one command. |
| `minecraft-logs` | Opens `logs/latest.log` in [lnav](https://lnav.org), which understands its format: filter by level or logger, search, jump between warnings, or query it with SQL (`;SELECT logger, count(*) FROM minecraft_log GROUP BY logger`). Pass other log files to open those instead. |

The dashboard and `minecraft-rcon` talk to the server over RCON on port 25575. `minecraft-server` turns it on and
generates its password once, in `rcon.password` in the data folder (readable only by you). RCON listens on every
address the server does, so keep port 25575 closed in your router.

## Backups

| Path | Back up? | Why |
| --- | --- | --- |
| `~/.local/share/minecraft-server` | **Yes** | The world, mod configs changed in-game, ban lists and player data. Keep backups private: it holds Floodgate's `key.pem` and the Xbox account's login token (`cache.json`). |
| `~/.local/state/minecraft-server` | Optional | Logs and crash reports only. |
| `~/.cache/minecraft-server` | No | Libraries and the Minecraft jar, downloaded again on the next start. |
| `server/`, the pack | No | In the repo. They're copied over the data folder on every start. |

Stop the server (`stop` in its console) before copying the data folder, so the world isn't saved halfway.
To restore, put the folder back at the same path. If `key.pem` or `cache.json` is missing, the server
generates a new key or asks for a new Xbox sign-in.

## Releases

Push a tag like `hantverk-v0.1.0`. CI checks the index, builds the `.mrpack` and attaches it to a GitHub release.
Bump `version` in `pack.toml` first.

## Installing from the hosted pack

Players and servers can stay in sync using [packwiz-installer](https://packwiz.infra.link/tutorials/installing/packwiz-installer/) pointed at:

```
https://raw.githubusercontent.com/ricoschouten/nix/main/packages/minecraft-server/pack/pack.toml
```
