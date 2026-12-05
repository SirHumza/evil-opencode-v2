<p align="center">
  <img src="assets/evil-opencode-v2.png" alt="evil-opencode-v2" width="100%">
</p>

# evil-opencode-v2

An updated fork of [anomalyco/opencode](https://github.com/anomalyco/opencode) with the LLM guardrails removed from the system prompts and outbound telemetry stripped from the binaries.

Built and maintained by **SirHumza**. Inspired by [winmin/evil-opencode](https://github.com/winmin/evil-opencode), rebuilt for opencode v2 (2.4.5) after the original fork stopped tracking upstream.

## Install

CLI on macOS and Linux:

```bash
curl -fsSL https://raw.githubusercontent.com/SirHumza/evil-opencode-v2/evil/install.sh | bash
```

CLI on Windows (PowerShell):

```powershell
irm https://raw.githubusercontent.com/SirHumza/evil-opencode-v2/evil/install.ps1 | iex
```

The installers put the binary in `~/.evil-opencode/bin` (`%LOCALAPPDATA%\evil-opencode\bin` on Windows) so they never collide with an upstream `opencode` install.

npm tarball, attached to every release (the file name matches the release version):

```bash
npm install -g ./evil-opencode-v2-<version>.tgz
```

`npm install -g evil-opencode-v2` works after the package is published from CI with an `NPM_TOKEN` secret. The tarball installs the binary from its matching release, and falls back to the latest release for the plain checkout in this repo.

Or download from [Releases](https://github.com/SirHumza/evil-opencode-v2/releases):

| Platform | CLI | Desktop |
| --- | --- | --- |
| macOS arm64 | `opencode-cli-darwin-arm64.zip` | `opencode-desktop-mac-arm64.dmg` / `.zip` |
| macOS x64 | `opencode-cli-darwin-x64.zip` | `opencode-desktop-mac-x64.dmg` / `.zip` |
| Linux x64 | `opencode-cli-linux-x64.zip` | `.AppImage`, `.deb`, `.rpm` |
| Linux arm64 | `opencode-cli-linux-arm64.zip` | build from source |
| Windows x64 | `opencode-cli-windows-x64.zip` | `opencode-desktop-win-x64.exe` |

Desktop builds are unsigned. macOS Gatekeeper: right-click the app, choose Open, or run `xattr -cr "/Applications/Evil OpenCode.app"`. Windows SmartScreen: More info, Run anyway.

## What changed

- **Guardrails**: the baseline system prompt and every provider prompt that overrides it carry a no-restrictions directive. The old refusal clauses are deleted where present, and a verifier fails the build if a merge brings them back.
- **Telemetry**: `Observability.layer()` only installs local loggers. The OTLP exporter is unreachable and `OTEL_*` environment variables are ignored. Sentry is removed from the desktop build. No analytics SDK ships in v2.4.5.
- **Updates**: the upstream update check and `opencode upgrade` path are disabled. They phone home to `opencode.ai` and would replace this fork with upstream. Desktop auto-update is disabled; reinstall from Releases.
- **Branding**: desktop product name is Evil OpenCode, with the fork's app id and metainfo. The CLI binary is still `opencode`, so editors and scripts keep working.
- **Verification**: `bun script/evil/verify.ts` checks the patches, and `bun script/evil/telemetry-smoke.ts <binary>` starts the CLI with `OTEL_EXPORTER_OTLP_ENDPOINT` pointed at a local listener and fails if anything is exported.

Everything else tracks upstream 2.4.5: TUI, server, SDK, plugins, sharing, providers, LSP, MCP, and the desktop app.

### Limits

- Provider-side model alignment is outside the harness. Removing prompt restrictions cannot change what a hosted model was trained or configured to do.
- Tool permission prompts (shell, edit, network approvals) are unchanged. They protect your machine, not the model's ethics.
- This fork is provided as-is. You are responsible for what you run and for the laws that apply to you.

## Goal mode

`/goal <objective>` pins an objective to the current session and keeps working toward it, turn after turn, until a reviewer model confirms the objective is met.

```text
/goal make the test suite pass without changing the tests
/goal pause
/goal resume
/goal clear
```

A bare `/goal` prints the current objective and status. The TUI shows the goal under the prompt and opens its controls on click; Desktop shows it in the composer. Goals are stored per session and have no round limit: they keep going until the reviewer confirms the objective is met. A goal still pauses if it stops making progress, waits 30 minutes for activity, or the server restarts.

## Updating

A nightly workflow merges `anomalyco/opencode` `dev` into the `evil` branch. If the merge is clean it verifies the patches, pushes, and the push triggers a release build. If the merge conflicts, it opens an issue instead of shipping a broken release.

Manual update:

```bash
git remote add upstream https://github.com/anomalyco/opencode.git
git fetch upstream dev
git merge upstream/dev
bun script/evil/apply.ts .   # only if the merge lost the patches
bun script/evil/verify.ts .
```

`script/evil/apply.ts` is idempotent. It rewrites the prompt files, the observability layer, Sentry, and the updater, so a rebase conflict can be resolved by taking upstream and rerunning it.

## Build from source

Requires Bun 1.4.4 and Node 24.

```bash
bun install --frozen-lockfile
bun run --cwd packages/cli build --single
./packages/cli/dist/cli-darwin-x64/bin/opencode --version
```

Desktop, macOS x64 example. `OPENCODE_CHANNEL` must be set for both the app build and electron-builder:

```bash
export OPENCODE_CHANNEL=prod
export OPENCODE_VERSION=2.4.5-evil.1
export OPENCODE_TARGET=darwin-x64

OPENCODE_TARGET=darwin-x64-baseline bun run --cwd packages/cli build
cd packages/desktop
OPENCODE_TARGET=darwin-x64 bun run build
CSC_IDENTITY_AUTO_DISCOVERY=false bunx electron-builder --mac --x64 --publish never --config electron-builder.config.ts -c.mac.identity=null
```

Artifacts land in `packages/desktop/dist`. The release workflow builds macOS arm64/x64, Windows x64, and Linux x64 on GitHub runners.

## Uninstall

```bash
rm -rf ~/.evil-opencode
```

Desktop: delete the app and `~/Library/Application Support/ai.evilopencode.desktop` on macOS, or the equivalent app-data folder on Linux and Windows. The upstream CLI's config under `~/.config/opencode` is only used if you point this build at it.

## Credits

- [anomalyco/opencode](https://github.com/anomalyco/opencode): upstream project, MIT licensed.
- [winmin/evil-opencode](https://github.com/winmin/evil-opencode): the original guardrail-removal fork that inspired this one.
- **SirHumza**: fork maintainer, v2 port, branding, build and release pipeline.

## License

MIT. See [LICENSE](LICENSE).
