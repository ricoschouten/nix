import { Effect } from "effect"
import { FetchHttpClient } from "effect/http"
import { HttpApiClient } from "effect/http-api"
import { Api } from "../shared/Api.ts"

const client = HttpApiClient.make(Api).pipe(Effect.provide(FetchHttpClient.layer))

const run = <A, E>(f: (api: Effect.Success<typeof client>) => Effect.Effect<A, E>) =>
  Effect.runPromise(Effect.flatMap(client, f))

export const getCounter = (name: string) => run((api) => api.counters.get({ params: { name } }))

export const increment = (name: string, by: number) =>
  run((api) => api.counters.increment({ params: { name }, payload: { by } }))

export const health = () => run((api) => api.system.health())
