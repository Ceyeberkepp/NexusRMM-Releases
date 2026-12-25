#!/bin/sh
# NexusRMM one-click installer (public bootstrap).
#
# Canonical source: deploy/installer/public-bootstrap.sh in the
# private NexusRMM repo; published verbatim as install.sh in
# Ceyeberkepp/NexusRMM-Releases. Keep the two identical.
#
#   curl -fsSL https://raw.githubusercontent.com/Ceyeberkepp/NexusRMM-Releases/main/install.sh | sh
#
# Installs missing prerequisites itself (curl, ca-certificates, tar,
# sha256sum), downloads the bundle for this architecture AND its
# published .sha256, verifies the SHA-256 before extracting, and
# only then runs the bundle installer. A missing/mismatched checksum
# fails closed: nothing is extracted or executed.
set -eu
VERSION="0.1.41"
DOWNLOAD_ONLY=0
for arg in "$@"; do
  case "$arg" in
    --download-only) DOWNLOAD_ONLY=1 ;;
    -h|--help)
      echo "Usage: install.sh [--download-only] [installer options...]"
      echo "Downloads NexusRMM v$VERSION, verifies its SHA-256, and installs it."
      exit 0 ;;
  esac
done

# --- Prerequisites: install what's missing, don't ask the operator ---
missing=""
command -v curl >/dev/null 2>&1 || missing="$missing curl"
command -v tar >/dev/null 2>&1 || missing="$missing tar"
command -v sha256sum >/dev/null 2>&1 || missing="$missing coreutils"
[ -f /etc/ssl/certs/ca-certificates.crt ] || missing="$missing ca-certificates"
if [ -n "$missing" ]; then
  echo "Installing missing prerequisites:$missing"
  if command -v apt-get >/dev/null 2>&1; then
    # shellcheck disable=SC2086
    apt-get update && apt-get install -y $missing
  elif command -v dnf >/dev/null 2>&1; then
    # shellcheck disable=SC2086
    dnf install -y $missing
  elif command -v yum >/dev/null 2>&1; then
    # shellcheck disable=SC2086
    yum install -y $missing
  elif command -v apk >/dev/null 2>&1; then
    # apk names differ: coreutils provides sha256sum there too.
    # shellcheck disable=SC2086
    apk add --no-cache $missing
  else
    echo "error: missing prerequisites ($missing) and no apt-get/dnf/yum/apk to install them." >&2
    exit 1
  fi
fi
command -v curl >/dev/null 2>&1 || { echo "error: curl is still missing; cannot download." >&2; exit 1; }
command -v tar >/dev/null 2>&1 || { echo "error: tar is still missing; cannot extract." >&2; exit 1; }
command -v sha256sum >/dev/null 2>&1 || {
  echo "error: sha256sum is still missing; refusing to install an unverified bundle." >&2
  exit 1
}

ARCH=$(uname -m)
case "$ARCH" in
  x86_64|amd64) PKG="nexusrmm-$VERSION-linux-x64" ;;
  aarch64|arm64) PKG="nexusrmm-$VERSION-linux-arm64" ;;
  *) echo "Unsupported architecture: $ARCH" >&2; exit 1 ;;
esac

# Disk-backed work dir next to where the operator runs this: /tmp can
# be a small tmpfs (a 512M /tmp broke extraction of the ~195MB bundle
# plus its ~700MB unpacked tree), so never download/extract there.
WORK_DIR=$(mktemp -d "./nexusrmm-bootstrap.XXXXXX")
BASE="https://github.com/Ceyeberkepp/NexusRMM-Releases/releases/download/v$VERSION"
echo "Downloading $PKG to $WORK_DIR ..."
curl -fL --retry 3 "$BASE/$PKG.tar.gz" -o "$WORK_DIR/$PKG.tar.gz"
curl -fL --retry 3 "$BASE/$PKG.tar.gz.sha256" -o "$WORK_DIR/$PKG.tar.gz.sha256" || {
  echo "error: release v$VERSION publishes no $PKG.tar.gz.sha256; refusing to install an unverified bundle." >&2
  exit 1
}

# --- SHA-256 verification (fail closed, before any extraction) -------
expected=$(awk 'NR==1 {print $1}' "$WORK_DIR/$PKG.tar.gz.sha256")
named=$(awk 'NR==1 {print $2}' "$WORK_DIR/$PKG.tar.gz.sha256" | sed 's/^\*//')
case "$expected" in
  *[!0-9a-fA-F]*|'')
    echo "error: published checksum for $PKG.tar.gz is malformed; refusing to install." >&2
    exit 1 ;;
esac
if [ "${#expected}" -ne 64 ]; then
  echo "error: published checksum for $PKG.tar.gz is malformed; refusing to install." >&2
  exit 1
fi
if [ -n "$named" ] && [ "$named" != "$PKG.tar.gz" ]; then
  echo "error: published checksum names '$named', not '$PKG.tar.gz'; refusing to install." >&2
  exit 1
fi
actual=$(sha256sum "$WORK_DIR/$PKG.tar.gz" | awk '{print $1}')
# Case-insensitive compare without depending on tr extensions.
expected_lc=$(printf '%s' "$expected" | tr 'A-F' 'a-f')
actual_lc=$(printf '%s' "$actual" | tr 'A-F' 'a-f')
if [ "$actual_lc" != "$expected_lc" ]; then
  echo "error: sha256 verification FAILED for $PKG.tar.gz (expected $expected_lc, got $actual_lc); refusing to extract or install a corrupt/tampered bundle." >&2
  exit 1
fi
echo "sha256 verified: $PKG.tar.gz"

tar xzf "$WORK_DIR/$PKG.tar.gz" -C "$WORK_DIR"
if [ "$DOWNLOAD_ONLY" = "1" ]; then
  echo "Download-only: bundle ready at $WORK_DIR/$PKG"
  exit 0
fi
cd "$WORK_DIR/$PKG"
# Strip the bootstrap's own --download-only if present (handled above,
# so it never reaches here); pass everything else through untouched.
./install.sh "$@"
