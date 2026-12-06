import { CloudflareCluster, CloudflareDurableObjects } from "@effect/platform-cloudflare"
import { Layer, ManagedRuntime } from "effect"
import { HttpRouter, HttpServer } from "effect/http"
import { CounterEntity, CounterEntityLayer } from "./CounterEntity.ts"
import { HttpLive } from "./Http.ts"

export {
  ClusterDurableQueue,
  ClusterEntity,
  ClusterSingleton,
  ClusterWorkflow,
} from "@effect/platform-cloudflare/CloudflareDurableObjects"

export interface Env {
  readonly CLUSTER_ENTITY: DurableObjectNamespace
  readonly CLUSTER_WORKFLOW: DurableObjectNamespace
  readonly CLUSTER_QUEUE: DurableObjectNamespace
  readonly CLUSTER_SINGLETON: DurableObjectNamespace
}

const memoMap = Layer.makeMemoMapUnsafe()

const build = async (env: Env) => {
  const cluster = CounterEntityLayer.pipe(
    Layer.provideMerge(
      CloudflareCluster.layer({
        entities: [CounterEntity],
        entityNamespace: env.CLUSTER_ENTITY,
        workflowNamespace: env.CLUSTER_WORKFLOW,
        queueNamespace: env.CLUSTER_QUEUE,
        singletonNamespace: env.CLUSTER_SINGLETON,
      }),
    ),
  )
  const context = await ManagedRuntime.make(cluster, { memoMap }).context()
  const web = HttpRouter.toWebHandler(
    HttpLive.pipe(Layer.provide(cluster), Layer.provide(HttpServer.layerServices)),
    { memoMap },
  )
  return { context, fetch: (request: Request) => web.handler(request) }
}

let application: ReturnType<typeof build> | undefined

const app = (env: Env) => {
  application ??= build(env).catch((error: unknown) => {
    application = undefined
    throw error
  })
  return application
}

const initialize = CloudflareDurableObjects.setInitializer(
  async (env: Env) => (await app(env)).context,
)

export default {
  async fetch(request, env) {
    await initialize(env)
    return (await app(env)).fetch(request)
  },
} satisfies ExportedHandler<Env>
