#!/bin/sh
# NexusRMM one-click installer
set -e
VERSION="0.1.30"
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
# Disk-backed work dir next to where the operator runs this: /tmp can
# be a small tmpfs (a 512M /tmp broke extraction of the ~195MB bundle
# plus its ~700MB unpacked tree), so never download/extract there.
WORK_DIR=$(mktemp -d "./nexusrmm-bootstrap.XXXXXX")
echo "Downloading $PKG to $WORK_DIR ..."
curl -fL "https://github.com/Ceyeberkepp/NexusRMM-Releases/releases/download/v$VERSION/$PKG.tar.gz" -o "$WORK_DIR/$PKG.tar.gz"
tar xzf "$WORK_DIR/$PKG.tar.gz" -C "$WORK_DIR"
cd "$WORK_DIR/$PKG"
./install.sh "$@"
