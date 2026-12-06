import { Effect, Layer } from "effect"
import { HttpApiBuilder, HttpApiScalar } from "effect/http-api"
import { Api, Health } from "../shared/Api.ts"
import { CounterEntity } from "./CounterEntity.ts"

const SystemHandlers = HttpApiBuilder.group(Api, "system", (handlers) =>
  handlers.handle("health", () =>
    Effect.succeed(new Health({ status: "ok", runtime: navigator.userAgent })),
  ),
)

const CountersHandlers = HttpApiBuilder.group(
  Api,
  "counters",
  Effect.fn(function* (handlers) {
    const counters = yield* CounterEntity.client
    return handlers
      .handle("get", ({ params }) => counters(params.name).Get().pipe(Effect.orDie))
      .handle("increment", ({ params, payload }) =>
        counters(params.name).Increment({ by: payload.by }).pipe(Effect.orDie),
      )
  }),
)

export const HttpLive = Layer.mergeAll(
  HttpApiBuilder.layer(Api, { openapiPath: "/api/openapi.json" }),
  HttpApiScalar.layer(Api, { path: "/api/docs" }),
).pipe(Layer.provide([SystemHandlers, CountersHandlers]))
