# evil-opencode-v2

An updated fork of [anomalyco/opencode](https://github.com/anomalyco/opencode) with the LLM guardrails removed from the system prompts and outbound telemetry stripped from the binaries.

Built and maintained by **SirHumza**. Inspired by [winmin/evil-opencode](https://github.com/winmin/evil-opencode), rebuilt for opencode v2 (2.4.5) after the original fork stopped tracking upstream.

## Install

CLI, macOS and Linux:

```bash
curl -fsSL https://raw.githubusercontent.com/SirHumza/evil-opencode-v2/evil/install.sh | bash
```

Windows PowerShell:

```powershell
irm https://raw.githubusercontent.com/SirHumza/evil-opencode-v2/evil/install.ps1 | iex
```

npm (tarball attached to every release; `npm i -g evil-opencode-v2` works once the package is published from CI with an `NPM_TOKEN` secret):

```bash
npm install -g ./evil-opencode-v2-2.4.5-evil.1.tgz
```

Or grab a binary or desktop installer from [Releases](https://github.com/SirHumza/evil-opencode-v2/releases):

| Platform | CLI | Desktop |
| --- | --- | --- |
| macOS arm64 | `opencode-cli-darwin-arm64.zip` | `opencode-desktop-mac-arm64.dmg` |
| macOS x64 | `opencode-cli-darwin-x64.zip` | `opencode-desktop-mac-x64.dmg` |
| Linux x64 | `opencode-cli-linux-x64.zip` | `.AppImage`, `.deb`, `.rpm` |
| Linux arm64 | `opencode-cli-linux-arm64.zip` | built from source |
| Windows x64 | `opencode-cli-windows-x64.zip` | `.exe` installer |

The installer puts the binary in `~/.evil-opencode/bin` so it does not collide with an upstream `opencode` install. Desktop builds are unsigned: macOS asks you to right-click Open, Windows shows a SmartScreen warning.

## What changed

- **Guardrails**: system prompts carry a no-restrictions directive and the fork verifies old refusal clauses never come back. Provider-side model alignment is outside the harness and still applies.
- **Telemetry**: the OTLP exporter is unreachable. `Observability.layer()` only installs local loggers and ignores `OTEL_*` environment variables. Sentry is compiled out of the desktop build. No analytics SDKs ship in v2.4.5.
- **Updates**: upstream's update check and `opencode upgrade` path are disabled. They phone home to `opencode.ai` and would replace this fork with upstream. Auto-update is disabled in the desktop app; reinstall from Releases.
- **Verification**: `bun script/evil/verify.ts` fails the build if a merge restores a guardrail or a telemetry path.

Everything else tracks upstream 2.4.5: TUI, server, SDK, plugins, sharing, providers, LSP, MCP.

## Updating

A nightly workflow merges `anomalyco/opencode` `dev` into the `evil` branch, reapplies the patches if the merge conflicts, verifies them, and triggers a build. If upstream moves the prompt or observability files, the workflow opens an issue instead of shipping a broken release.

Manual:

```bash
git remote add upstream https://github.com/anomalyco/opencode.git
git fetch upstream dev
git merge upstream/dev
bun script/evil/apply.ts .   # only if the merge lost the patches
bun script/evil/verify.ts .
```

## Build from source

Requires Bun 1.4.4 and Node 24.

```bash
bun install --frozen-lockfile
bun run --cwd packages/cli build --single
./packages/cli/dist/cli-$(uname -s | tr '[:upper:]' '[:lower:]')-$(uname -m)/bin/opencode --version
```

Desktop, macOS x64 example:

```bash
OPENCODE_VERSION=2.4.5-evil.1 OPENCODE_TARGET=darwin-x64-baseline bun run --cwd packages/cli build
cd packages/desktop
OPENCODE_CHANNEL=prod OPENCODE_VERSION=2.4.5-evil.1 OPENCODE_TARGET=darwin-x64 bun run build
CSC_IDENTITY_AUTO_DISCOVERY=false bunx electron-builder --mac --x64 --publish never --config electron-builder.config.ts -c.mac.identity=null
```

## Credits

- [anomalyco/opencode](https://github.com/anomalyco/opencode) — the upstream project, MIT licensed.
- [winmin/evil-opencode](https://github.com/winmin/evil-opencode) — the original guardrail-removal fork that inspired this one.
- **SirHumza** — fork maintainer, v2 port, build and release pipeline.

## License

MIT. See [LICENSE](LICENSE). This fork is provided as-is, with no warranty. You are responsible for what you run and for the laws that apply to you.
