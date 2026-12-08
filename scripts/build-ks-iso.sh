#!/usr/bin/env bash
# Build oemdrv-ks.iso (volume label OEMDRV) from ks/ks.cfg for the test VM.
#   scripts/build-ks-iso.sh           rebuild oemdrv-ks.iso at the repo root
#   scripts/build-ks-iso.sh --check   compare the ks.cfg inside the ISO with ks/ks.cfg
# Exit codes: 0 ok, 1 ISO out of date, 2 usage / missing xorriso / build error.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
ks="$root/ks/ks.cfg"
iso="$root/oemdrv-ks.iso"

usage() {
  echo "usage: scripts/build-ks-iso.sh [--check]" >&2
  exit 2
}

# check: 0 when the ISO's /ks.cfg equals ks/ks.cfg, 1 otherwise (diff printed).
check() {
  local tmpdir rc=0
  tmpdir=$(mktemp -d)
  if [[ -f "$iso" ]] \
    && xorriso -osirrox on -indev "$iso" -extract /ks.cfg "$tmpdir/ks.cfg" >/dev/null 2>&1 \
    && cmp -s "$tmpdir/ks.cfg" "$ks"; then
    echo "oemdrv-ks.iso is up to date"
  else
    if [[ -f "$tmpdir/ks.cfg" ]]; then
      diff -u --label "oemdrv-ks.iso:/ks.cfg" --label "ks/ks.cfg" "$tmpdir/ks.cfg" "$ks" || true
    else
      echo "oemdrv-ks.iso is missing or holds no /ks.cfg" >&2
    fi
    echo "rebuild: scripts/build-ks-iso.sh" >&2
    rc=1
  fi
  rm -rf "$tmpdir"
  return "$rc"
}

build() {
  local tmp
  tmp=$(mktemp "$root/.oemdrv-ks.iso.XXXXXX")
  # shellcheck disable=SC2064 # expand $tmp now: it is local to this function
  trap "rm -f '$tmp'" EXIT
  if ! xorriso -as mkisofs -V OEMDRV -J -r -o "$tmp" "$ks" >/dev/null 2>&1; then
    echo "xorriso failed to build the ISO" >&2
    exit 2
  fi
  chmod 0644 "$tmp" # mktemp creates it 0600
  mv "$tmp" "$iso"
  trap - EXIT
  if ! check; then
    echo "built ISO does not match ks/ks.cfg" >&2
    exit 2
  fi
}

case $# in
  0) mode=build ;;
  1) [[ $1 == --check ]] || usage; mode=check ;;
  *) usage ;;
esac

if ! command -v xorriso >/dev/null 2>&1; then
  echo "xorriso not found: install it with 'sudo dnf install xorriso'" >&2
  exit 2
fi

if [[ $mode == check ]]; then
  check
else
  build
fi
