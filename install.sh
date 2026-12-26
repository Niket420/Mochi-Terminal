#!/bin/bash
# Installs Mochi Terminal on an Apple Silicon Mac.
set -euo pipefail

URL="https://github.com/Niket420/Mochi-Terminal/releases/download/v0.3.0/Mochi-Terminal-arm64.zip"
SHA256="4d571a8a685c68a563654b43200135bd6223a333e43ec9086ee7cf8e433738f0"
APP="Mochi Terminal.app"

main() {
  [[ $(uname -s) == Darwin && $(sysctl -n hw.optional.arm64 2>/dev/null) == 1 ]] ||
    { echo "Mochi Terminal needs a Mac with Apple Silicon (M1 or newer)." >&2; exit 1; }

  [[ $(sw_vers -productVersion | cut -d. -f1) -ge 13 ]] ||
    { echo "Mochi Terminal needs macOS 13 or later." >&2; exit 1; }

  local dir="${MOCHI_DIR:-/Applications}"
  mkdir -p "$dir" 2>/dev/null || true
  if [[ ! -w $dir ]]; then dir="$HOME/Applications"; mkdir -p "$dir"; fi

  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT

  echo "Downloading Mochi Terminal..."
  curl -fL --progress-bar "$URL" -o "$tmp/mochi.zip"
  echo "$SHA256  $tmp/mochi.zip" | shasum -a 256 -c - >/dev/null 2>&1 ||
    { echo "The download doesn't match the expected file. Nothing was installed." >&2; exit 1; }

  ditto -x -k "$tmp/mochi.zip" "$tmp/unpacked"
  [[ -d "$tmp/unpacked/$APP" ]] || { echo "The download is incomplete. Nothing was installed." >&2; exit 1; }
  if pgrep -f "$dir/$APP/Contents/MacOS/" >/dev/null; then
    echo "Quit Mochi Terminal first, then run this again." >&2; exit 1
  fi
  rm -rf "${dir:?}/$APP"
  mv "$tmp/unpacked/$APP" "$dir/"

  echo "Installed in $dir."
  [[ -n ${MOCHI_NO_OPEN:-} ]] || open "$dir/$APP"
}

main   # everything runs from here, so a half-downloaded script does nothing
