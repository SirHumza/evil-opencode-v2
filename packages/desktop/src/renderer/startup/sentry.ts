import pkg from "../../../package.json"

export function desktopVersion() {
  return import.meta.env.OPENCODE_VERSION ?? pkg.version
}

export async function initializeSentry(version: string) {
  // evil-opencode: error reporting disabled. Never load the Sentry SDK.
  void version
}
