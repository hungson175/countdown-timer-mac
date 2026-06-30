#!/bin/bash
#
# Countdown Timer — one-line installer for macOS
#
#   curl -fsSL https://raw.githubusercontent.com/hungson175/countdown-timer-mac/main/install.sh | bash
#
# Downloads the latest prebuilt app, installs it to /Applications, clears the
# download quarantine so it opens without a Gatekeeper prompt, and launches it.
# No Xcode or developer tools required.

set -euo pipefail

REPO="hungson175/countdown-timer-mac"
APP_NAME="Countdown Timer.app"
DEST="/Applications/$APP_NAME"
ASSET_URL="https://github.com/$REPO/releases/latest/download/CountdownTimer.zip"

if [ "$(uname -s)" != "Darwin" ]; then
  echo "✗ This installer is for macOS only."
  exit 1
fi

echo "⏱  Installing Countdown Timer…"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "→ Downloading latest release…"
curl -fsSL "$ASSET_URL" -o "$TMP/CountdownTimer.zip"

echo "→ Unpacking…"
ditto -x -k "$TMP/CountdownTimer.zip" "$TMP/out"
SRC="$(/usr/bin/find "$TMP/out" -maxdepth 2 -name '*.app' -print -quit)"
if [ -z "$SRC" ]; then
  echo "✗ Could not find the app inside the archive."
  exit 1
fi

echo "→ Quitting any running copy…"
/usr/bin/pkill -x CountdownTimer 2>/dev/null || true
sleep 1

echo "→ Installing to /Applications…"
rm -rf "$DEST"
ditto "$SRC" "$DEST"

echo "→ Clearing quarantine & signing…"
/usr/bin/xattr -dr com.apple.quarantine "$DEST" 2>/dev/null || true
/usr/bin/codesign --force --deep --sign - "$DEST" >/dev/null 2>&1 || true

echo "→ Launching…"
open "$DEST"

echo "✅ Done — Countdown Timer is in your Applications folder."
