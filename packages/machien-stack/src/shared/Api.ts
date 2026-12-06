import { Schema } from "effect"
import { HttpApi, HttpApiEndpoint, HttpApiGroup, HttpApiMiddleware, OpenApi } from "effect/http-api"
import { Counter, CounterName, Step } from "./Counter.ts"

export class Health extends Schema.Class<Health>("Health")({
  status: Schema.Literal("ok"),
  runtime: Schema.String,
}) {}

export class SystemApi extends HttpApiGroup.make("system").add(
  HttpApiEndpoint.get("health", "/health", { success: Health }),
) {}

export class CountersApi extends HttpApiGroup.make("counters")
  .add(
    HttpApiEndpoint.get("get", "/:name", {
      params: { name: CounterName },
      success: Counter,
    }),
    HttpApiEndpoint.post("increment", "/:name/increment", {
      params: { name: CounterName },
      payload: Schema.Struct({ by: Step }),
      success: Counter,
    }),
  )
  .prefix("/counters") {}

export class Api extends HttpApi.make("machien-stack")
  .add(SystemApi)
  .add(CountersApi)
  .prefix("/api")
  .middleware(HttpApiMiddleware.ProblemDetails)
  .annotateMerge(OpenApi.annotations({ title: "machien-stack" })) {}
