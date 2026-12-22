#!/bin/sh
# NexusRMM one-click installer
set -e
VERSION="0.1.28"
if ! command -v curl >/dev/null 2>&1 || ! command -v tar >/dev/null 2>&1; then
  if command -v apt-get >/dev/null 2>&1; then
    apt-get update && apt-get install -y curl ca-certificates tar
  elif command -v dnf >/dev/null 2>&1; then
    dnf install -y curl ca-certificates tar
  elif command -v apk >/dev/null 2>&1; then
    apk add --no-cache curl ca-certificates tar
  fi
fi
ARCH=$(uname -m)
case "$ARCH" in
  x86_64|amd64) PKG="nexusrmm-$VERSION-linux-x64" ;;
  aarch64|arm64) PKG="nexusrmm-$VERSION-linux-arm64" ;;
  *) echo "Unsupported architecture: $ARCH"; exit 1 ;;
esac
echo "Downloading $PKG ..."
curl -fL "https://github.com/Ceyeberkepp/NexusRMM-Releases/releases/download/v$VERSION/$PKG.tar.gz" -o "/tmp/$PKG.tar.gz"
tar xzf "/tmp/$PKG.tar.gz" -C /tmp
cd "/tmp/$PKG"
./install.sh "$@"
