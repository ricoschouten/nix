import { Schema } from "effect"

export const CounterName = Schema.String.check(Schema.isPattern(/^[a-z0-9][a-z0-9-]{0,62}$/))

export const Step = Schema.Int.check(Schema.isBetween({ minimum: 1, maximum: 1000 }))

export class Increment extends Schema.Class<Increment>("Increment")({
  by: Step,
  at: Schema.Number,
}) {}

export class Counter extends Schema.Class<Counter>("Counter")({
  name: CounterName,
  count: Schema.Int,
  history: Schema.Array(Increment),
}) {}
