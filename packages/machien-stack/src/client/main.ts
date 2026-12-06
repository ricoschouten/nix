import "@ui-sdk/core/web.css"
import "./app.css"
import { render } from "@solidjs/web"
import { App } from "./App.tsx"
import "./agent.ts"

render(() => App(), document.getElementById("app")!)
