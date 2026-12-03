#!/bin/sh
set -eu

REPO="voracompute/desktop-releases"
ARCH="$(uname -m)"

if [ "$(uname -s)" != "Darwin" ]; then
  echo "vora-desktop installer currently supports macOS. Download builds from https://github.com/${REPO}/releases" >&2
  exit 1
fi

VERSION="${VORA_DESKTOP_VERSION:-}"
if [ -z "$VERSION" ]; then
  VERSION="$(curl -fsSL "https://api.github.com/repos/${REPO}/releases/latest" | sed -n 's/.*"tag_name":[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)"
fi
if [ -z "$VERSION" ]; then
  echo "Could not resolve latest Vora Compute release version from GitHub." >&2
  exit 1
fi

VER_NO_V="${VERSION#v}"
if [ "$ARCH" = "arm64" ]; then
  ASSET="Vora.Compute-${VER_NO_V}-arm64-mac.zip"
else
  ASSET="Vora.Compute-${VER_NO_V}-mac.zip"
fi

TMP_DIR="$(mktemp -d)"
cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

echo "Downloading Vora Compute ${VERSION} (${ARCH})..."
curl -fL --progress-bar "https://github.com/${REPO}/releases/download/${VERSION}/${ASSET}" -o "${TMP_DIR}/${ASSET}"
curl -fsSL "https://github.com/${REPO}/releases/download/${VERSION}/SHA256SUMS.txt" -o "${TMP_DIR}/SHA256SUMS.txt"

EXPECTED_SHA="$(awk -v f="$ASSET" '$2 == f { print $1 }' "${TMP_DIR}/SHA256SUMS.txt")"
ACTUAL_SHA="$(shasum -a 256 "${TMP_DIR}/${ASSET}" | awk '{ print $1 }')"

if [ -z "$EXPECTED_SHA" ] || [ "$EXPECTED_SHA" != "$ACTUAL_SHA" ]; then
  echo "SHA-256 verification failed for ${ASSET} (expected ${EXPECTED_SHA:-missing}, got ${ACTUAL_SHA})." >&2
  exit 1
fi

echo "Extracting to /Applications/Vora Compute.app..."
ditto -x -k "${TMP_DIR}/${ASSET}" "${TMP_DIR}/out"
osascript -e 'tell application "Vora Compute" to quit' >/dev/null 2>&1 || true
pkill -f "/Applications/Vora Compute.app" 2>/dev/null || true
rm -rf "/Applications/Vora Compute.app"
mv "${TMP_DIR}/out/Vora Compute.app" "/Applications/Vora Compute.app"

echo "Installed /Applications/Vora Compute.app (${VERSION})."
