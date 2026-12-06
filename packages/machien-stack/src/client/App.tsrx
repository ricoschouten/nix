import {
  action,
  createMemo,
  createOptimistic,
  createOptimisticStore,
  createSignal,
  Errored,
  isPending,
  latest,
  Loading,
  onCleanup,
  onFlush,
  refresh,
  Reveal,
} from "solid-js"
import { HISTORY, Increment } from "../shared/Counter.ts"
import { getCounter, health, increment } from "./api.ts"

const time = new Intl.DateTimeFormat(undefined, { timeStyle: "medium" })

function abortable<A>(run: (signal: AbortSignal) => Promise<A>) {
  const controller = new AbortController()
  onCleanup(() => controller.abort())
  return run(controller.signal)
}

export function App() @{
  const [name, setName] = createSignal("machien")
  const [nameDraft, setNameDraft] = createSignal("machien")
  const [stepDraft, setStepDraft] = createSignal("1")
  const step = createMemo(() => Math.min(Math.max(Math.trunc(Number(stepDraft())) || 1, 1), 1000))
  const [saving, setSaving] = createOptimistic(false)
  const [failure, setFailure] = createSignal<string>()

  const runtime = createMemo(async () => (await abortable(health)).runtime)
  const [counter, setCounter] = createOptimisticStore(
    () => abortable((signal) => getCounter(name(), signal)),
    null,
    { key: "seq" },
  )

  let guesses = 0
  const bump = action(function* (target: string, by: number) {
    setSaving(true)
    setCounter((draft) => {
      draft.count += by
      draft.history.unshift(new Increment({ seq: --guesses, by, at: Date.now() }))
      draft.history.splice(HISTORY)
    })
    yield increment(target, by)
    refresh(counter)
  })

  <>
    <style>
      main {
        font-family: ui-sans-serif, system-ui, sans-serif;
        max-width: 32rem;
        margin: 4rem auto;
        padding: 0 1.5rem;
        color: #1c1c1e;
      }
      h1 { font-size: 1.25rem; margin: 0 0 0.25rem; }
      h2 { font-size: 1rem; font-weight: 500; margin: 2rem 0 0; }
      .muted { color: #6e6e73; font-size: 0.85rem; margin: 0; }
      form { display: flex; gap: 0.5rem; align-items: center; margin: 1.5rem 0 1rem; }
      input { font: inherit; padding: 0.4rem 0.6rem; border: 1px solid #c7c7cc; border-radius: 0.4rem; }
      input[name="name"] { flex: 1; }
      input[name="step"] { width: 4.5rem; }
      button { font: inherit; padding: 0.4rem 1rem; border: 0; border-radius: 0.4rem; background: #1c1c1e; color: white; cursor: pointer; }
      section { transition: opacity 0.15s; }
      section[aria-busy="true"] { opacity: 0.4; }
      .count { font-size: 4rem; font-variant-numeric: tabular-nums; margin: 1rem 0; }
      ol { list-style: none; padding: 0; margin: 0; font-size: 0.9rem; }
      li { display: flex; justify-content: space-between; padding: 0.35rem 0; border-top: 1px solid #e5e5ea; }
      li[aria-busy="true"] { color: #6e6e73; }
      .error { color: #c62828; }
    </style>
    <main>
      <h1>{"machien-stack"}</h1>
      <Reveal order="together">
        <Errored
          fallback={(error, reset) => (
            <p class="muted error">
              {"API unreachable: " + String(error()) + " "}
              <button type="button" onClick={() => reset()}>{"Retry"}</button>
            </p>
          )}
        >
          <Loading fallback={<p class="muted">{"Connecting…"}</p>}>
            <p class="muted">{"Served by " + runtime()}</p>
          </Loading>
        </Errored>

        <Errored
          fallback={(error, reset) => (
            <p class="error">
              {String(error()) + " "}
              <button type="button" onClick={() => reset()}>{"Retry"}</button>
            </p>
          )}
        >
          <Loading fallback={<div class="count muted">{"…"}</div>}>
            <section aria-busy={isPending(() => counter.count) ? "true" : "false"}>
              <h2>
                {isPending(() => counter.count) ? "Loading " + latest(name) + "…" : counter.name}
              </h2>
              <div class="count">{counter.count}</div>
              <ol>
                @for (const entry of counter.history; key entry.seq) {
                  <li aria-busy={entry().seq < 0 ? "true" : "false"}>
                    <span>{"+" + entry().by}</span>
                    <span class="muted">{entry().seq < 0 ? "saving…" : time.format(entry().at)}</span>
                  </li>
                } @empty {
                  <li class="muted">{"No increments yet"}</li>
                }
              </ol>
            </section>
          </Loading>
        </Errored>
      </Reveal>

      <form
        onSubmit={(event) => {
          event.preventDefault()
          onFlush(() => setFailure(undefined))
          bump(name(), step()).catch((error) => setFailure(String(error)))
        }}
      >
        <input
          name="name"
          aria-label="Counter name"
          value={nameDraft()}
          required
          pattern="[a-z0-9][a-z0-9\-]{0,62}"
          title="1 to 63 lowercase letters, digits and dashes, starting with a letter or digit"
          onInput={(event) => setNameDraft(event.currentTarget.value)}
          onChange={(event) => {
            if (event.currentTarget.checkValidity()) setName(nameDraft())
          }}
        />
        <input
          name="step"
          type="number"
          aria-label="Step"
          min="1"
          max="1000"
          value={stepDraft()}
          onInput={(event) => setStepDraft(event.currentTarget.value)}
        />
        <button type="submit">{"+" + step()}</button>
        @if (saving()) {
          <span class="muted">{"Saving…"}</span>
        }
      </form>

      @if (failure()) {
        <p class="error">{failure()}</p>
      }
    </main>
  </>
}
