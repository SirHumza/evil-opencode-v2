#!/usr/bin/env node
const { spawn } = require("node:child_process")
const path = require("node:path")

const binary = path.join(__dirname, "vendor", process.platform === "win32" ? "opencode.exe" : "opencode")
const child = spawn(binary, process.argv.slice(2), { stdio: "inherit" })
child.on("error", (error) => {
  console.error(`evil-opencode-v2: ${error.message}. Reinstall with: npm i -g evil-opencode-v2`)
  process.exit(1)
})
child.on("exit", (code, signal) => {
  if (signal) process.kill(process.pid, signal)
  else process.exit(code ?? 1)
})
