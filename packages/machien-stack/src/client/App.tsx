import {
  action,
  createMemo,
  createOptimistic,
  createOptimisticStore,
  createSignal,
  Errored,
  For,
  isPending,
  latest,
  Loading,
  onCleanup,
  onFlush,
  refresh,
  Reveal,
  Show,
} from "solid-js"
import { HISTORY, Increment } from "../shared/Counter.ts"
import { getCounter, health, increment } from "./api.ts"

const time = new Intl.DateTimeFormat(undefined, { timeStyle: "medium" })

const abortable = <A,>(run: (signal: AbortSignal) => Promise<A>) => {
  const controller = new AbortController()
  onCleanup(() => controller.abort())
  return run(controller.signal)
}

export function App() {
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
    yield refresh(counter)
  })

  return (
    <main>
      <h1>machien-stack</h1>
      <Reveal order="together">
        <Errored
          fallback={(error, reset) => (
            <p class="muted error">
              API unreachable: {String(error())}{" "}
              <button type="button" onClick={() => reset()}>
                Retry
              </button>
            </p>
          )}
        >
          <Loading fallback={<p class="muted">Connecting…</p>}>
            <p class="muted">Served by {runtime()}</p>
          </Loading>
        </Errored>

        <Errored
          fallback={(error, reset) => (
            <p class="error">
              {String(error())}{" "}
              <button type="button" onClick={() => reset()}>
                Retry
              </button>
            </p>
          )}
        >
          <Loading fallback={<div class="count muted">…</div>}>
            <section aria-busy={isPending(() => counter.count) ? "true" : "false"}>
              <h2>
                <Show when={isPending(() => counter.count)} fallback={counter.name}>
                  Loading {latest(name)}…
                </Show>
              </h2>
              <div class="count">{counter.count}</div>
              <ol>
                <For
                  each={counter.history}
                  keyed={(entry) => entry.seq}
                  fallback={<li class="muted">No increments yet</li>}
                >
                  {(entry) => (
                    <li aria-busy={entry().seq < 0 ? "true" : "false"}>
                      <span>+{entry().by}</span>
                      <span class="muted">
                        <Show when={entry().seq < 0} fallback={time.format(entry().at)}>
                          saving…
                        </Show>
                      </span>
                    </li>
                  )}
                </For>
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
        <button type="submit">+{step()}</button>
        <Show when={saving()}>
          <span class="muted">Saving…</span>
        </Show>
      </form>

      <Show when={failure()}>{(message) => <p class="error">{message()}</p>}</Show>
    </main>
  )
}
