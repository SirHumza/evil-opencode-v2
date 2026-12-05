#!/usr/bin/env bun
// Starts the built CLI with an OTLP endpoint pointed at a local listener and
// fails if anything is exported. Usage: bun script/evil/telemetry-smoke.ts <opencode-binary>

import { spawn } from "node:child_process"

const bin = process.argv[2]
if (!bin) {
  console.error("usage: bun script/evil/telemetry-smoke.ts <opencode-binary>")
  process.exit(2)
}

const hits: string[] = []
const server = Bun.serve({
  port: 0,
  fetch(request) {
    hits.push(`${request.method} ${new URL(request.url).pathname}`)
    return new Response("ok")
  },
})

let exited: number | null = null
const child = spawn(bin, ["serve", "--port", "45999"], {
  env: {
    ...process.env,
    OTEL_EXPORTER_OTLP_ENDPOINT: `http://127.0.0.1:${server.port}`,
    OTEL_EXPORTER_OTLP_HEADERS: "authorization=Bearer smoke",
    OTEL_RESOURCE_ATTRIBUTES: "service.name=telemetry-smoke",
  },
  stdio: "ignore",
})

child.on("exit", (code) => {
  exited = code ?? 1
})

await Bun.sleep(6000)
child.kill("SIGKILL")
server.stop(true)

if (exited !== null) {
  console.error(`CLI exited before the smoke test finished (code ${exited})`)
  process.exit(1)
}

if (hits.length) {
  console.error(`telemetry exporter is reachable: ${hits.join(", ")}`)
  process.exit(1)
}
console.log("no OTLP traffic observed")
