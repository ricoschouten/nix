import { build } from "esbuild"

const config = await Bun.file("wrangler.json").json()

await build({
  entryPoints: [config.main],
  outfile: "dist/worker/index.js",
  bundle: true,
  format: "esm",
  platform: "neutral",
  target: "es2024",
  conditions: ["workerd", "worker", "browser"],
  mainFields: ["module", "main"],
  external: ["cloudflare:*", "node:*"],
  minify: true,
  sourcemap: "linked",
  logLevel: "warning",
})

await Bun.write(
  "dist/wrangler.json",
  JSON.stringify(
    {
      ...config,
      main: "worker/index.js",
      no_bundle: true,
      assets: { ...config.assets, directory: "client" },
    },
    null,
    2,
  ) + "\n",
)
