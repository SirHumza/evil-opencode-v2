#!/usr/bin/env node
// Downloads the CLI binary for this package version from the fork's GitHub releases.
const fs = require("node:fs")
const path = require("node:path")
const AdmZip = require("adm-zip")
const pkg = require("./package.json")

const repo = "SirHumza/evil-opencode-v2"
const headers = { "user-agent": `evil-opencode-v2/${pkg.version}` }

function target() {
  const platform = process.platform === "win32" ? "windows" : process.platform
  if (!["darwin", "linux", "windows"].includes(platform)) throw new Error(`unsupported platform: ${process.platform}`)
  const arch = process.arch === "arm64" ? "arm64" : process.arch === "x64" ? "x64" : null
  if (!arch) throw new Error(`unsupported architecture: ${process.arch}`)
  return `${platform}-${arch}`
}

const name = target()
const assetName = `opencode-cli-${name}.zip`

async function release() {
  const pinned = await fetch(`https://api.github.com/repos/${repo}/releases/tags/v${pkg.version}`, { headers })
  if (pinned.ok) {
    const data = await pinned.json()
    if (data.assets.some((asset) => asset.name === assetName)) return data
  }
  const latest = await fetch(`https://api.github.com/repos/${repo}/releases/latest`, { headers })
  if (!latest.ok) throw new Error(`GitHub API returned ${latest.status}`)
  return latest.json()
}

async function main() {
  const data = await release()
  const asset = data.assets.find((item) => item.name === assetName)
  if (!asset) throw new Error(`release ${data.tag_name} has no build for ${name}`)

  const archive = await fetch(asset.browser_download_url, { headers })
  if (!archive.ok) throw new Error(`download returned ${archive.status}`)
  const zip = new AdmZip(Buffer.from(await archive.arrayBuffer()))
  const entry = zip.getEntries().find((item) => /(^|\/)opencode(\.exe)?$/.test(item.entryName))
  if (!entry) throw new Error("archive did not contain the opencode binary")

  const vendor = path.join(__dirname, "vendor")
  fs.mkdirSync(vendor, { recursive: true })
  const binary = path.join(vendor, process.platform === "win32" ? "opencode.exe" : "opencode")
  fs.writeFileSync(binary, entry.getData())
  if (process.platform !== "win32") fs.chmodSync(binary, 0o755)
  console.log(`evil-opencode-v2 ${data.tag_name} installed for ${name}`)
}

main().catch((error) => {
  console.error(`evil-opencode-v2 install failed: ${error.message}`)
  process.exit(1)
})
