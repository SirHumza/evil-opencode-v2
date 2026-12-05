#!/usr/bin/env bash
set -euo pipefail

# evil-opencode-v2 installer
# Usage: curl -fsSL https://raw.githubusercontent.com/SirHumza/evil-opencode-v2/evil/install.sh | bash
# Env: VERSION=v2.4.5-evil.1  EVIL_OPENCODE_DIR=$HOME/.evil-opencode

REPO="SirHumza/evil-opencode-v2"
VERSION="${VERSION:-latest}"
DIR="${EVIL_OPENCODE_DIR:-$HOME/.evil-opencode}"
BIN="$DIR/bin/opencode"

say() { printf '%s\n' "$*"; }
fail() { printf 'error: %s\n' "$*" >&2; exit 1; }

case "$(uname -s)" in
  Darwin) os=darwin ;;
  Linux) os=linux ;;
  *) fail "unsupported OS: $(uname -s)" ;;
esac

case "$(uname -m)" in
  arm64 | aarch64) arch=arm64 ;;
  x86_64 | amd64) arch=x64 ;;
  *) fail "unsupported architecture: $(uname -m)" ;;
esac

target="$os-$arch"
command -v curl >/dev/null || fail "curl is required"
command -v unzip >/dev/null || fail "unzip is required"

if [ "$VERSION" = latest ]; then
  api="https://api.github.com/repos/$REPO/releases/latest"
else
  case "$VERSION" in v*) tag="$VERSION" ;; *) tag="v$VERSION" ;; esac
  api="https://api.github.com/repos/$REPO/releases/tags/$tag"
fi

say "resolving $REPO $VERSION ($target)"
url="$(curl -fsSL "$api" | grep -o "https://[^\"]*opencode-cli-$target\.zip" | head -n1 || true)"
[ -n "$url" ] || fail "no CLI build for $target in that release"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
say "downloading $url"
curl -fL --progress-bar -o "$tmp/opencode.zip" "$url"
if curl -fsSL "${url%/*}/SHA256SUMS" -o "$tmp/SHA256SUMS" 2>/dev/null; then
  expected="$(grep " opencode-cli-$target\.zip\$" "$tmp/SHA256SUMS" | awk '{print $1}' | head -n1)"
  if [ -n "$expected" ]; then
    if command -v sha256sum >/dev/null; then actual="$(sha256sum "$tmp/opencode.zip" | awk '{print $1}')"
    else actual="$(shasum -a 256 "$tmp/opencode.zip" | awk '{print $1}')"; fi
    [ "$actual" = "$expected" ] || fail "checksum mismatch for opencode-cli-$target.zip"
    say "checksum verified"
  fi
fi
unzip -qo "$tmp/opencode.zip" -d "$tmp/out"
bin="$(find "$tmp/out" -type f -name opencode -o -type f -name opencode.exe | head -n1)"
[ -n "$bin" ] || fail "archive did not contain the opencode binary"

mkdir -p "$DIR/bin"
install -m 0755 "$bin" "$BIN"
ln -sf "$BIN" "$DIR/bin/evilopencode"
say "installed $("$BIN" --version 2>/dev/null || echo evil-opencode) at $BIN"
say "run it as: evilopencode"

case ":$PATH:" in
  *":$DIR/bin:"*) ;;
  *)
    say ""
    say "Add it to your shell:"
    say "  export PATH=\"$DIR/bin:\$PATH\""
    ;;
esac
