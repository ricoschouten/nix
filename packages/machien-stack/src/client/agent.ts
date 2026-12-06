import { createAgent, registerTools } from "@ui-sdk/solid/agent"

export const agent = createAgent()

const unregister = registerTools(agent, { allow: (step) => !step.confirm })

if (import.meta.hot) import.meta.hot.dispose(unregister)
