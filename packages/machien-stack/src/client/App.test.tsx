import { render } from "@solidjs/web"
import { createAgent } from "@ui-sdk/solid/agent"
import { afterEach, beforeEach, expect, test, vi } from "vitest"
import { App } from "./App.tsx"

const counters = new Map<string, Array<{ seq: number; by: number; at: number }>>()

const json = (body: unknown) => {
  const bytes = new TextEncoder().encode(JSON.stringify(body))
  const response = new Response(bytes, { headers: { "content-type": "application/json" } })
  response.arrayBuffer = async () => {
    const buffer = new ArrayBuffer(bytes.byteLength)
    new Uint8Array(buffer).set(bytes)
    return buffer
  }
  return response
}

const counter = (name: string) => {
  const history = counters.get(name) ?? []
  return {
    name,
    count: history.reduce((sum, entry) => sum + entry.by, 0),
    history: [...history].reverse(),
  }
}

const api = async (input: RequestInfo | URL, init?: RequestInit) => {
  const request = new Request(input, init)
  const path = new URL(request.url).pathname
  if (path === "/api/health") return json({ status: "ok", runtime: "test" })
  const increment = path.match(/^\/api\/counters\/([^/]+)\/increment$/)
  if (increment && request.method === "POST") {
    const name = increment[1]!
    const { by } = (await request.json()) as { by: number }
    const history = counters.get(name) ?? []
    history.push({ seq: history.length + 1, by, at: Date.now() })
    counters.set(name, history)
    return json(counter(name))
  }
  const get = path.match(/^\/api\/counters\/([^/]+)$/)
  if (get) return json(counter(get[1]!))
  return new Response(null, { status: 404 })
}

let dispose = () => {}

beforeEach(() => {
  counters.clear()
  vi.stubGlobal("fetch", vi.fn(api))
  const root = document.createElement("div")
  document.body.appendChild(root)
  dispose = render(() => App(), root)
})

afterEach(() => {
  dispose()
  document.body.replaceChildren()
  vi.unstubAllGlobals()
})

const agent = createAgent()

test("an agent can find every control and add to a counter", async () => {
  await vi.waitFor(() => expect(document.querySelector("h2")?.textContent).toBe("machien"))

  const components = agent
    .snapshot()
    .filter((entry) => !entry.offPage && entry.component !== "more")
  for (const entry of components) {
    expect(entry.label, `${entry.component} ${entry.ref} has no name`).toBeTruthy()
  }
  const labels = components.map((entry) => entry.label)
  for (const label of ["Counter", "Step", "Add 1"]) {
    expect(labels, `${label} is missing from the snapshot`).toContain(label)
  }

  const result = await agent.act({
    steps: [
      { ref: "Counter", action: "setValue", args: ["agents"] },
      { ref: "Step", action: "setValue", args: [5] },
      { ref: "Add", action: "press" },
    ],
  })
  expect(result.ok, result.error?.message).toBe(true)

  await vi.waitFor(() => {
    expect(document.querySelector("h2")?.textContent).toBe("agents")
    expect(document.querySelector(".count")?.textContent).toBe("5")
  })
  expect(counters.get("agents")?.map((entry) => entry.by)).toEqual([5])
})
