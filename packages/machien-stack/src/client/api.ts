import { Context, Layer, ManagedRuntime } from "effect"
import { FetchHttpClient } from "effect/http"
import { HttpApiClient } from "effect/http-api"
import { Api } from "../shared/Api.ts"

export class ApiClient extends Context.Service<ApiClient, HttpApiClient.ForApi<typeof Api>>()(
  "machien-stack/client/ApiClient",
  { make: HttpApiClient.make(Api) },
) {
  static readonly layer = Layer.effect(ApiClient, ApiClient.make).pipe(
    Layer.provide(FetchHttpClient.layer),
  )
}

const runtime = ManagedRuntime.make(ApiClient.layer)

export const getCounter = (name: string, signal?: AbortSignal) =>
  runtime.runPromise(
    ApiClient.use((api) => api.counters.get({ params: { name } })),
    { signal },
  )

export const increment = (name: string, by: number) =>
  runtime.runPromise(
    ApiClient.use((api) => api.counters.increment({ params: { name }, payload: { by } })),
  )

export const health = (signal?: AbortSignal) =>
  runtime.runPromise(
    ApiClient.use((api) => api.system.health()),
    { signal },
  )
