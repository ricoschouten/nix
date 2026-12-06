import { CloudflareCluster } from "@effect/platform-cloudflare"
import { Effect } from "effect"
import { Entity } from "effect/cluster"
import { Rpc } from "effect/rpc"
import { Counter, HISTORY, Increment, Step } from "../shared/Counter.ts"

export const CounterEntity = Entity.make("Counter", [
  Rpc.make("Get", { success: Counter }),
  Rpc.make("Increment", { payload: { by: Step }, success: Counter }),
])

export const CounterEntityLayer = CounterEntity.toLayer(
  Effect.gen(function* () {
    const address = yield* Entity.CurrentAddress
    const sql = yield* CloudflareCluster.DurableObjectSqlClient.orDie
    yield* sql`CREATE TABLE IF NOT EXISTS increments (
      seq INTEGER PRIMARY KEY AUTOINCREMENT,
      by INTEGER NOT NULL,
      at INTEGER NOT NULL
    )`

    const read = Effect.gen(function* () {
      const [total] = yield* sql<{ readonly count: number }>`
        SELECT COALESCE(SUM(by), 0) AS count FROM increments`
      const rows = yield* sql<{ readonly seq: number; readonly by: number; readonly at: number }>`
        SELECT seq, by, at FROM increments ORDER BY seq DESC LIMIT ${HISTORY}`
      return new Counter({
        name: address.entityId,
        count: total?.count ?? 0,
        history: rows.map((row) => new Increment(row)),
      })
    })

    return CounterEntity.of({
      Get: () => read.pipe(Effect.orDie),
      Increment: ({ payload }) =>
        sql`INSERT INTO increments (by, at) VALUES (${payload.by}, ${Date.now()})`.pipe(
          Effect.andThen(read),
          Effect.orDie,
        ),
    })
  }).pipe(Effect.orDie),
)
