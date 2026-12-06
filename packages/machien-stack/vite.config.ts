import solid from "@solidjs/vite-plugin"
import { defineConfig } from "vite-plus"

const worker = process.env.MACHIEN_STACK_WORKER ?? "http://localhost:8787"

export default defineConfig({
  plugins: [solid()],
  build: { outDir: "dist/client" },
  server: { proxy: { "/api": worker } },
  optimizeDeps: { exclude: ["@ui-sdk/core"] },
  test: { environment: "jsdom" },
  lint: {
    ignorePatterns: ["dist/**", ".celld/**"],
    options: { typeAware: true, typeCheck: true },
  },
  fmt: { semi: false, ignorePatterns: ["dist/**", ".celld/**", "bun.lock"] },
})
