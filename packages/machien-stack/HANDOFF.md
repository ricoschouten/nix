# machien-stack handoff

Where this work stands, why it exists, and what is open, for whoever picks it up next. How to build and
develop it is in [README.md](README.md). The repo's rules are in `CLAUDE.md` at the root.

## Intent

The user wants the actual application they will run, built on:

- the same celld backend as the guestbook example in `packages/celld`;
- Effect (effect-ts) for the server, using its Cloudflare Workers integration;
- the latest Vite+ tooling, running on Bun;
- the latest Solid, with components written in TSRX;
- one `wrangler.json` as the configuration everything works from.

Everything lives as a package in this repo, every tool on its latest version (ask the user when unsure),
and the user tests it on the `wsl` host. The counter app is a placeholder that exercises the whole stack
end to end; the real application is still to be decided with the user.

## Inspiration

The idea came from the YouTube video "You should not sleep on these Effect features" by backpine labs
(https://youtu.be/Q--UzyuNuFY). Its transcript could not be read, so only the title, the user's request
and Effect's own docs shaped the result. The "integration" the user had in mind is
`@effect/platform-cloudflare`: Effect Cluster entities run as Durable Objects, and each entity keeps its
state in that object's SQLite storage. If the video shows other Effect features worth using, watch it
with the user before building on guesses.

## What exists

- `packages/celld`: celld 0.6.3 (denoland/celld) from its release binaries, pinned with tack, with
  esbuild on `PATH`, plus the guestbook example. `modules/services/celld.nix` runs the example on
  `localhost:8482`.
- `packages/machien-stack`: an Effect `HttpApi` under `/api` (health, counters, OpenAPI at
  `/api/openapi.json`, Scalar docs at `/api/docs`) and a `Counter` Effect Cluster entity whose increments
  live in its Durable Object's SQLite. The client is Solid 2 in `App.tsrx` with a typed client derived
  from the same `HttpApi`, built once as an Effect service and run through a `ManagedRuntime`. `modules/services/machien-stack.nix` serves the built package with celld on
  `localhost:8483`, from a copy in `/var/lib/machien-stack/app`.
- Validation: requests are checked against the API's schemas and invalid ones get a 400
  `application/problem+json` body; an unexpected failure in a counter is logged with its cause and
  answered with the documented 500 problem.

Verified on celld 0.6.3: health, counters persisting across restarts, the static client, the API docs,
the 400 responses, `bun run check` (`vp check`, then `tsrs`) and `nix build .#machien-stack`. The client's
async behaviour was checked in headless Chromium against `bun run dev`: switching counters, a fast
double switch, a failing and two concurrent increments, a failing fetch and its retry. Not yet done: a
`nixos switch` on the branch (the user runs that) and a look in the user's own browser.

## Decisions and why

- **celld, not workerd.** A first version ran its own workerd; the user wanted the same celld backend
  as the guestbook, so `celld dev` reads `wrangler.json` directly.
- **TSRX through `@solidjs/vite-plugin`.** It compiles `.tsrx` natively; the separate TSRX Vite plugin
  conflicted with it.
- **Type checks with `tsrs --runExternalCode` and `@tsrx/content-mapper`.** TypeScript 7.0.2 cannot
  check `.tsrx`; `vp check` cannot pass that flag to its own checker, so `tsrs` runs after it.
- **One cluster layer for HTTP and Durable Objects.** `src/worker/index.ts` shares a memo map between
  the `ManagedRuntime` that `setInitializer` hands to the Durable Objects and the HTTP web handler, so
  both see the same cluster.
- **`scripts/dist.ts`.** esbuild bundles the Worker into `dist/worker/index.js` and writes
  `dist/wrangler.json` with `no_bundle: true`, so `dist/` is a self-contained celld project that the
  Nix package installs and the service copies.
- **Nix build.** `bun.lock`'s packages are a fixed-output derivation with one hash per system (only
  `x86_64-linux` is set); the build symlinks Bun as `node` and runs `patchShebangs` and `autoPatchelf`.
  Bun comes from nixpkgs (1.4.4 when this was written; 1.4.5 was the latest release).
- **Solid 2 async in the client.** The counter is a `createOptimisticStore` over the fetch, keyed by
  `seq`; an increment is an `action` that writes a guess (count and a history row with a negative `seq`),
  yields the request and refreshes. Guesses revert when it settles, so failures need no cleanup.
  `createOptimistic(false)` is the "Saving…" flag. Switching counters keeps the old one on screen with
  `isPending` and names the new one with `latest`. Fetches get an `AbortSignal` that `onCleanup` aborts,
  so a superseded fetch is cancelled. `Errored` offers a retry through `reset`, and `Reveal` shows the
  status line and the counter together. Inputs keep their text in draft signals.
- **`seq` on each increment, mutable `count` and `history`.** `seq` is the table's key, so the list and
  the store reconcile by identity rather than timestamp. `Schema.mutableKey`/`Schema.mutable` let the
  store's draft be mutated in place, which Solid asks for (`IMMUTABLE_UPDATE_IN_STORE`); the worker
  never mutates them. `HISTORY` lives in `src/shared/Counter.ts` for both sides.
- **`<Loading>`/`<Errored>` and `aria-busy` instead of `@try` and dynamic `class`.** `@solidjs/compiler`
  2.0.4 (latest, used by `@solidjs/vite-plugin` 3.0.1) has two bugs with TSRX: a `@catch (error)`
  binding receives `Errored`'s accessor uncalled, and a dynamic `class` in a component with scoped
  `<style>` is stringified (`"[object Object] tsrx-…"`). The components and the attribute avoid both.
- **No `.local` name.** `celld.local` and `machien-stack.local` (Caddy, Avahi, quick tunnels) came from
  the mail experiment and live on the `mail` branch; on this branch the services are plain localhost
  ports.

## Open items

- What the real application is. Ask the user; the counters are a stand-in.
- celld answers unknown paths with 404 instead of `index.html`, so client-side routes need the Worker to
  serve the page (the assets' `single-page-application` setting is ignored by celld).
- `node_modules` hashes for `aarch64-linux` and `aarch64-darwin` (see the README's procedure).
- Whether to report the two `@solidjs/compiler` bugs upstream, and to go back to `@try` and dynamic
  `class` once they are fixed.
- Formatting for this package is undecided: `vp fmt` (oxfmt), Prettier and Biome were compared, and the
  user will choose. `vite.config.ts` currently sets `fmt.semi = false`.
- Whether celld and machien-stack land on `main` together, and when: the user decides.
- A `nixos switch` on this branch and a browser check, by the user.

## Running it from this branch

```sh
nix build "git+file://$HOME/repos/ricoschouten/nix?ref=machien-stack#machien-stack"
sudo nixos-rebuild test --flake "git+file://$HOME/repos/ricoschouten/nix?ref=machien-stack#wsl"
```

`test` activates the branch's system until the next reboot; the app is then on `http://localhost:8483`
and the guestbook on `http://localhost:8482`.
