import { Effect, Layer } from "effect"
import { HttpApiBuilder, HttpApiError, HttpApiMiddleware, HttpApiScalar } from "effect/http-api"
import { Api, Health } from "../shared/Api.ts"
import { CounterEntity } from "./CounterEntity.ts"

const SystemHandlers = HttpApiBuilder.group(Api, "system", (handlers) =>
  handlers.handle("health", () =>
    Effect.succeed(new Health({ status: "ok", runtime: navigator.userAgent })),
  ),
)

const internal = <A, E, R>(effect: Effect.Effect<A, E, R>) =>
  effect.pipe(
    Effect.catchCause((cause) =>
      Effect.logError("counter request failed", cause).pipe(
        Effect.andThen(Effect.fail(new HttpApiError.InternalServerErrorProblem())),
      ),
    ),
  )

const CountersHandlers = HttpApiBuilder.group(
  Api,
  "counters",
  Effect.fn(function* (handlers) {
    const counters = yield* CounterEntity.client
    return handlers
      .handle("get", ({ params }) => internal(counters(params.name).Get()))
      .handle("increment", ({ params, payload }) =>
        internal(counters(params.name).Increment({ by: payload.by })),
      )
  }),
)

export const HttpLive = Layer.mergeAll(
  HttpApiBuilder.layer(Api, { openapiPath: "/api/openapi.json" }),
  HttpApiScalar.layer(Api, { path: "/api/docs" }),
).pipe(
  Layer.provide([SystemHandlers, CountersHandlers]),
  Layer.provide(HttpApiMiddleware.layerProblemDetails({ includeDetails: true })),
)
