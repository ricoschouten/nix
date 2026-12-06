import { Button } from "@ui-sdk/solid/button"
import { Field, FieldError, FieldLabel } from "@ui-sdk/solid/field"
import { Input } from "@ui-sdk/solid/input"
import {
  NumberInput,
  NumberInputControl,
  NumberInputDecrement,
  NumberInputGroup,
  NumberInputIncrement,
  NumberInputScrubArea,
} from "@ui-sdk/solid/number-input"
import {
  Timeline,
  TimelineConnector,
  TimelineItem,
  TimelineMarker,
  TimelineTime,
  TimelineTitle,
} from "@ui-sdk/solid/timeline"
import { ToastRegion, toast } from "@ui-sdk/solid/toast"
import { Schema } from "effect"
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
  refresh,
  Reveal,
  Show,
} from "solid-js"
import { CounterName, HISTORY, Increment } from "../shared/Counter.ts"
import { getCounter, health, increment } from "./api.ts"

const time = new Intl.DateTimeFormat(undefined, { timeStyle: "medium" })

const isCounterName = Schema.is(CounterName)

const abortable = <A,>(run: (signal: AbortSignal) => Promise<A>) => {
  const controller = new AbortController()
  onCleanup(() => controller.abort())
  return run(controller.signal)
}

export function App() {
  const [name, setName] = createSignal("machien")
  const [nameDraft, setNameDraft] = createSignal("machien")
  const [step, setStep] = createSignal(1)
  const [saving, setSaving] = createOptimistic(false)

  const open = (value: string) => {
    if (isCounterName(value)) setName(value)
  }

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
              API unreachable: {String(error())} <Button onClick={() => reset()}>Retry</Button>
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
              {String(error())} <Button onClick={() => reset()}>Retry</Button>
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
              <Show
                when={counter.history.length > 0}
                fallback={<p class="muted">No increments yet</p>}
              >
                <Timeline aria-label="Increments">
                  <For each={counter.history} keyed={(entry) => entry.seq}>
                    {(entry) => (
                      <TimelineItem aria-busy={entry().seq < 0 ? "true" : "false"}>
                        <TimelineMarker />
                        <TimelineConnector />
                        <TimelineTitle>+{entry().by}</TimelineTitle>
                        <TimelineTime datetime={new Date(entry().at).toISOString()}>
                          <Show when={entry().seq < 0} fallback={time.format(entry().at)}>
                            saving…
                          </Show>
                        </TimelineTime>
                      </TimelineItem>
                    )}
                  </For>
                </Timeline>
              </Show>
            </section>
          </Loading>
        </Errored>
      </Reveal>

      <form
        onSubmit={(event) => {
          event.preventDefault()
          const target = name()
          bump(target, step()).catch((error) =>
            toast.error(`Couldn't add to ${target}`, { description: String(error) }),
          )
        }}
      >
        <Field name="name">
          <FieldLabel>Counter</FieldLabel>
          <Input
            value={nameDraft()}
            required
            pattern="[a-z0-9][a-z0-9\-]{0,62}"
            onValueChange={(value, details) => {
              setNameDraft(value)
              if (details.source === "agent") open(value)
            }}
            onChange={(event) => open(event.currentTarget.value)}
          />
          <FieldError match="patternMismatch">
            1 to 63 lowercase letters, digits and dashes, starting with a letter or digit.
          </FieldError>
          <FieldError match="valueMissing">Name a counter.</FieldError>
        </Field>
        <Field name="step">
          <NumberInput
            defaultValue={1}
            min={1}
            max={1000}
            required
            onValueChange={(value) => {
              if (value !== null) setStep(value)
            }}
          >
            <NumberInputScrubArea pixelsPerStep={4}>
              <FieldLabel>Step</FieldLabel>
            </NumberInputScrubArea>
            <NumberInputGroup>
              <NumberInputDecrement aria-label="Decrease step" />
              <NumberInputControl />
              <NumberInputIncrement aria-label="Increase step" />
            </NumberInputGroup>
          </NumberInput>
        </Field>
        <div class="actions">
          <Button type="submit" data-variant="solid">
            Add {step()}
          </Button>
          <Show when={saving()}>
            <span class="muted">Saving…</span>
          </Show>
        </div>
      </form>

      <ToastRegion />
    </main>
  )
}
