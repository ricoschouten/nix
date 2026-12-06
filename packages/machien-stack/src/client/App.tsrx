import { createMemo, createSignal, refresh } from "solid-js"
import { getCounter, health, increment } from "./api.ts"

const time = new Intl.DateTimeFormat(undefined, { timeStyle: "medium" })

export function App() @{
  const [name, setName] = createSignal("machien")
  const [step, setStep] = createSignal(1)
  const [busy, setBusy] = createSignal(false)
  const [failure, setFailure] = createSignal<string>()

  const runtime = createMemo(async () => (await health()).runtime)
  const counter = createMemo(async () => getCounter(name()))

  const bump = async () => {
    setBusy(true)
    setFailure(undefined)
    try {
      await increment(name(), step())
      refresh(counter)
    } catch (error) {
      setFailure(String(error))
    } finally {
      setBusy(false)
    }
  }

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
      .muted { color: #6e6e73; font-size: 0.85rem; margin: 0; }
      form { display: flex; gap: 0.5rem; margin: 2rem 0 1rem; }
      input { font: inherit; padding: 0.4rem 0.6rem; border: 1px solid #c7c7cc; border-radius: 0.4rem; }
      input[name="name"] { flex: 1; }
      input[name="step"] { width: 4.5rem; }
      button { font: inherit; padding: 0.4rem 1rem; border: 0; border-radius: 0.4rem; background: #1c1c1e; color: white; cursor: pointer; }
      button:disabled { opacity: 0.5; cursor: default; }
      .count { font-size: 4rem; font-variant-numeric: tabular-nums; margin: 1rem 0; }
      ol { list-style: none; padding: 0; margin: 0; font-size: 0.9rem; }
      li { display: flex; justify-content: space-between; padding: 0.35rem 0; border-top: 1px solid #e5e5ea; }
      .error { color: #c62828; }
    </style>
    <main>
      <h1>{"machien-stack"}</h1>
      @try {
        <p class="muted">{"Served by " + runtime()}</p>
      } @pending {
        <p class="muted">{"Connecting…"}</p>
      } @catch (error) {
        <p class="muted error">{"API unreachable: " + String(error)}</p>
      }

      <form
        onSubmit={(event) => {
          event.preventDefault()
          void bump()
        }}
      >
        <input
          name="name"
          aria-label="Counter name"
          value={name()}
          required
          pattern="[a-z0-9][a-z0-9\-]{0,62}"
          title="1 to 63 lowercase letters, digits and dashes, starting with a letter or digit"
          onChange={(event) => {
            if (event.currentTarget.checkValidity()) setName(event.currentTarget.value)
          }}
        />
        <input
          name="step"
          type="number"
          aria-label="Step"
          min="1"
          max="1000"
          value={step()}
          onChange={(event) => setStep(Number(event.currentTarget.value) || 1)}
        />
        <button type="submit" disabled={busy()}>{"+" + step()}</button>
      </form>

      @if (failure()) {
        <p class="error">{failure()}</p>
      }

      @try {
        <>
          <div class="count">{counter().count}</div>
        <ol>
          @for (const entry of counter().history; key entry.at) {
            <li>
              <span>{"+" + entry().by}</span>
              <span class="muted">{time.format(entry().at)}</span>
            </li>
          } @empty {
            <li class="muted">{"No increments yet"}</li>
          }
          </ol>
        </>
      } @pending {
        <div class="count muted">{"…"}</div>
      } @catch (error) {
        <p class="error">{String(error)}</p>
      }
    </main>
  </>
}
