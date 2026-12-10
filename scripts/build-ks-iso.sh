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

# Temp files and directories removed on any exit, interrupt included.
cleanup=()
trap 'rm -rf "${cleanup[@]}"' EXIT

# matches ISO OUT: 0 when ISO's /ks.cfg equals ks/ks.cfg, 1 otherwise. Prints
# nothing; leaves the extracted /ks.cfg at OUT when the ISO holds one.
matches() {
  local image=$1 out=$2
  [[ -f "$image" ]] \
    && xorriso -osirrox on -indev "$image" -extract /ks.cfg "$out" >/dev/null 2>&1 \
    && cmp -s "$out" "$ks"
}

# check: report whether oemdrv-ks.iso matches ks/ks.cfg (diff on a mismatch).
check() {
  local name=${iso##*/} tmpdir
  tmpdir=$(mktemp -d)
  cleanup+=("$tmpdir")
  if matches "$iso" "$tmpdir/ks.cfg"; then
    echo "$name is up to date"
    return 0
  fi
  if [[ -f "$tmpdir/ks.cfg" ]]; then
    diff -u --label "$name:/ks.cfg" --label "ks/ks.cfg" "$tmpdir/ks.cfg" "$ks" || true
  else
    echo "$name is missing or holds no /ks.cfg" >&2
  fi
  echo "rebuild: scripts/build-ks-iso.sh" >&2
  return 1
}

# build: write the ISO to a temp file, check it, and only then replace oemdrv-ks.iso.
build() {
  local tmp tmpdir
  tmp=$(mktemp "$root/.oemdrv-ks.iso.XXXXXX")
  tmpdir=$(mktemp -d)
  cleanup+=("$tmp" "$tmpdir")
  if ! xorriso -as mkisofs -V OEMDRV -J -r -o "$tmp" "$ks" >/dev/null 2>&1; then
    echo "xorriso failed to build the ISO" >&2
    exit 2
  fi
  if ! matches "$tmp" "$tmpdir/ks.cfg"; then
    echo "built ISO does not match ks/ks.cfg" >&2
    exit 2
  fi
  chmod 0644 "$tmp" # mktemp creates it 0600
  mv "$tmp" "$iso"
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
