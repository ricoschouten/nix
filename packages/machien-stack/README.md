# machien-stack

A Worker project for [celld](https://github.com/denoland/celld): an [Effect](https://effect.website) API and
Effect Cluster, with a Solid 2 client built by [Vite+](https://viteplus.dev) on [Bun](https://bun.com).

The example app is a set of named counters. Each counter is one Effect Cluster entity, which on celld is
one Durable Object, and it keeps its history in that object's SQLite database.

## Stack

| Layer                             | Package                                                | Version       |
| --------------------------------- | ------------------------------------------------------ | ------------- |
| Runtime                           | celld (`packages/celld`, pinned with tack)             | 0.6.3         |
| Server                            | `effect` (`effect/http-api`, `effect/cluster`)         | 4.2.0         |
| Cluster on Durable Objects        | `@effect/platform-cloudflare`                          | 4.2.0         |
| UI                                | `solid-js`, `@solidjs/web`                             | 2.0.5         |
| Components                        | `@ui-sdk/solid`, `@ui-sdk/core` (beta)                 | 0.1.0-beta.24 |
| JSX compiler                      | `@solidjs/vite-plugin`                                 | 3.0.1         |
| Toolchain                         | `vite-plus` (`vp`: dev, build, lint, fmt, type checks) | 1.9.0         |
| Package manager and build runtime | Bun, from nixpkgs                                      | 1.4.4         |

`wrangler.json` is the one configuration; celld reads it directly.

## Layout

| Path              | Holds                                                                                                   |
| ----------------- | ------------------------------------------------------------------------------------------------------- |
| `wrangler.json`   | The Worker: entry, static assets, and the four Durable Object classes of Effect Cluster                 |
| `src/shared/`     | The `HttpApi` definition and schemas, used by both the Worker and the browser                           |
| `src/worker/`     | The Worker entry, the API handlers and the `Counter` entity                                             |
| `src/client/`     | The Solid app: `App.tsx` and its test, its styles, the agent bridge, the typed API client and the entry |
| `scripts/dist.ts` | Bundles the Worker with esbuild into `dist/`, beside the built client                                   |
| `package.nix`     | Builds `dist/`: `nix build .#machien-stack`                                                             |

The service is `modules/services/machien-stack.nix`: on `wsl` it runs at `http://localhost:8483`.

## Develop

From this directory, with `celld` on `PATH` (it is on `wsl`) and Bun (`nix shell nixpkgs#bun`):

```sh
bun install
bun run dev      # celld on :8787 (API) and Vite+ on :5173 (UI, proxies /api)
bun run check    # vp check: format, lint and type checks
bun run test     # vp test: the app in jsdom, driven by a UI SDK agent
bun run build    # dist/: client, bundled Worker, and a wrangler.json for it
bun run start    # build, then serve dist/ with celld on :8787
```

Open http://localhost:5173 while developing. `/api/docs` is the OpenAPI UI, `/api/openapi.json` the spec.
celld keeps local state in `.celld/` beside the project, which git ignores.

## After changing dependencies

`package.nix` fetches `bun.lock`'s packages in a fixed-output derivation. Its hash covers the native binaries
for one system, so `hashes` has one entry per system; only `x86_64-linux` is set. After `bun install`
changes `bun.lock`, or to build on another system, set that entry to `lib.fakeHash`, run
`nix build .#machien-stack`, and copy the hash from the mismatch error.

## Notes

- The Durable Object state is keyed by the Worker `name` in `wrangler.json`. Renaming it starts from empty
  objects; the old ones stay in the state directory.
- celld migrates no stored state. If an unrelated error appears after a configuration change, old state may
  be the cause; `celld dev --clean` starts from empty.
- celld answers unknown paths with 404 rather than `index.html`, so client-side routes would need the
  Worker to serve the page.
