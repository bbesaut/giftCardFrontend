#!/usr/bin/env bash
# Smoke test of the macOS disk image: mounts it and checks what a user would see.
#
# Usage (from the repository root): installer/macos/test-dmg.sh <version>
# Fails (non-zero exit) on the first broken expectation. The image is mounted read-only
# and always detached, even on failure.
set -euo pipefail

version="${1:?Usage: $0 <version>}"
dmg="gift-card-front-${version}-macos.dmg"
app_name="Giftcards Management App"

[ -f "${dmg}" ] || { echo "Disk image not found: ${dmg}" >&2; exit 1; }

mount_point="$(mktemp -d)"
cleanup() {
  hdiutil detach "${mount_point}" -quiet -force 2>/dev/null || true
  rmdir "${mount_point}" 2>/dev/null || true
}
trap cleanup EXIT

check() {
  local description="$1"
  shift
  if "$@"; then
    echo "ok: ${description}"
  else
    echo "Disk image check failed: ${description}" >&2
    exit 1
  fi
}

# No -quiet: it would also swallow hdiutil's own error message on failure.
#
# Retried: right after build-dmg.sh's `hdiutil create`, attach intermittently fails on
# GitHub's macOS runners with "Resource temporarily unavailable" - diskarbitrationd/the disk
# image driver is transiently still busy from the create. Known CI flake, not a corrupt image.
attach_attempts=5
attempt=1
until hdiutil attach "${dmg}" -mountpoint "${mount_point}" -nobrowse -readonly; do
  if [ "${attempt}" -ge "${attach_attempts}" ]; then
    echo "hdiutil attach failed after ${attach_attempts} attempts" >&2
    exit 1
  fi
  wait_seconds=$((attempt * 2))
  echo "hdiutil attach failed (attempt ${attempt}/${attach_attempts}), retrying in ${wait_seconds}s..." >&2
  sleep "${wait_seconds}"
  attempt=$((attempt + 1))
done

check "app bundle is present" test -d "${mount_point}/${app_name}.app"
check "app executable is present" test -x "${mount_point}/${app_name}.app/Contents/MacOS/gift_card_front"
check "Info.plist is present" test -f "${mount_point}/${app_name}.app/Contents/Info.plist"
check "Applications shortcut points to /Applications" \
  test "$(readlink "${mount_point}/Applications")" = "/Applications"
