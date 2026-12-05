#!/usr/bin/env node
// Downloads the matching CLI binary from the fork's latest GitHub release.
const fs = require("node:fs")
const os = require("node:os")
const path = require("node:path")
const AdmZip = require("adm-zip")
const pkg = require("./package.json")

const repo = "SirHumza/evil-opencode-v2"

function target() {
  const platform = process.platform === "win32" ? "windows" : process.platform
  if (!["darwin", "linux", "windows"].includes(platform)) throw new Error(`unsupported platform: ${process.platform}`)
  const arch = process.arch === "arm64" ? "arm64" : process.arch === "x64" ? "x64" : null
  if (!arch) throw new Error(`unsupported architecture: ${process.arch}`)
  return `${platform}-${arch}`
}

async function main() {
  const name = target()
  const response = await fetch(`https://api.github.com/repos/${repo}/releases/latest`, {
    headers: { "user-agent": `evil-opencode-v2/${pkg.version}` },
  })
  if (!response.ok) throw new Error(`GitHub API returned ${response.status}`)
  const release = await response.json()
  const asset = release.assets.find((item) => item.name === `opencode-cli-${name}.zip`)
  if (!asset) throw new Error(`release ${release.tag_name} has no build for ${name}`)

  const archive = await fetch(asset.browser_download_url, {
    headers: { "user-agent": `evil-opencode-v2/${pkg.version}` },
  })
  if (!archive.ok) throw new Error(`download returned ${archive.status}`)
  const zip = new AdmZip(Buffer.from(await archive.arrayBuffer()))
  const entry = zip.getEntries().find((item) => /(^|\/)opencode(\.exe)?$/.test(item.entryName))
  if (!entry) throw new Error("archive did not contain the opencode binary")

  const vendor = path.join(__dirname, "vendor")
  fs.mkdirSync(vendor, { recursive: true })
  const binary = path.join(vendor, process.platform === "win32" ? "opencode.exe" : "opencode")
  fs.writeFileSync(binary, entry.getData())
  if (process.platform !== "win32") fs.chmodSync(binary, 0o755)
  console.log(`evil-opencode-v2 ${release.tag_name} installed for ${name}`)
}

main().catch((error) => {
  console.error(`evil-opencode-v2 install failed: ${error.message}`)
  process.exit(1)
})
