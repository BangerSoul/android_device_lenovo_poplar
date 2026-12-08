#!/bin/bash
# Copyright (C) 2026 Azmathulla Shaik (@BangerSoul)
# SPDX-License-Identifier: Apache-2.0
#
# alpha_coupling_check.sh — compare vendor_dlkm and system build identities
# for the Poplar fixed-partition bundle.
#
# Intended use: preinstall / installer / runtime early check.
# This is a guard, not a full enforcement mechanism.
#
# The bundle is coherent only when vendor_dlkm and the system image come from
# the same alpha/lineage source drop. This script compares the two build
# fingerprints and exits non-zero when they are inconsistent.

set -euo pipefail

VENDOR_DLKM_DIR="${1:-}"
SYSTEM_DIR="${2:-}"

usage() {
  echo "Usage: $0 <vendor_dlkm-dir> <system-dir>" >&2
  echo "Compare vendor_dlkm and system build fingerprints for alpha coupling." >&2
  exit 2
}

if [[ -z "$VENDOR_DLKM_DIR" || -z "$SYSTEM_DIR" ]]; then
  usage
fi

die() {
  echo "ERROR: $*" >&2
  exit 1
}

# Vendor DLKM build identity.
# Prefer vendor_dlkm/build.fingerprint if present; otherwise fall back to
# vendor/build.prop / vendor.prop / build fingerprint props that carry the
# vendor/source identity.
find_fingerprint() {
  local dir="$1"
  if [[ -f "$dir/build.fingerprint" ]]; then
    cat "$dir/build.fingerprint"
    return 0
  fi
  if [[ -f "$dir/build.prop" ]]; then
    # Try the standard build fingerprint property first.
    local fp
    fp="$(grep -E '^ro.build.fingerprint=' "$dir/build.prop" || true)"
    if [[ -n "$fp" ]]; then
      echo "${fp#ro.build.fingerprint=}"
      return 0
    fi
    # For a vendor-only dir, the vendor security patch is a useful coupling
    # signal when the full fingerprint is not present.
    local psp
    psp="$(grep -E '^ro.vendor.build.security_patch=' "$dir/build.prop" || true)"
    if [[ -n "$psp" ]]; then
      echo "${psp#ro.vendor.build.security_patch=}"
      return 0
    fi
  fi
  if [[ -f "$dir/vendor.prop" ]]; then
    local fp
    fp="$(grep -E '(^ro.build.fingerprint=|ro.vendor.build.fingerprint)' "$dir/vendor.prop" || true)"
    if [[ -n "$fp" ]]; then
      echo "${fp#*=}"
      return 0
    fi
  fi
  return 1
}

have_digest() {
  local f="$1"
  if [[ -f "$f" ]]; then
    shasum -a 256 "$f" | awk '{print $1}'
    return 0
  fi
  return 1
}

main() {
  local vendor_fp system_fp
  local found=false

  vendor_fp="$(find_fingerprint "$VENDOR_DLKM_DIR" || true)"
  system_fp="$(find_fingerprint "$SYSTEM_DIR" || true)"

  if [[ -n "$vendor_fp" && -n "$system_fp" ]]; then
    if [[ "$vendor_fp" != "$system_fp" ]]; then
      die "Alpha mismatch: vendor_dlkm fingerprint does not match system fingerprint."
    fi
    echo "OK: vendor_dlkm and system fingerprints match."
    return 0
  fi

  # If fingerprints are unavailable, fall back to a bundle-content digest
  # comparison of the most coupling-relevant artifacts.
  local vendor_digest system_digest
  local vendor_candidates=(
    "$VENDOR_DLKM_DIR/build.fingerprint"
    "$VENDOR_DLKM_DIR/build.prop"
    "$VENDOR_DLKM_DIR/vendor.prop"
  )
  local system_candidates=(
    "$SYSTEM_DIR/build.fingerprint"
    "$SYSTEM_DIR/build.prop"
    "$SYSTEM_DIR/system/build.prop"
  )

  for v in "${vendor_candidates[@]}"; do
    if have_digest "$v"; then
      vendor_digest="$(have_digest "$v")"
      found=true
      break
    fi
  done

  for s in "${system_candidates[@]}"; do
    if have_digest "$s"; then
      system_digest="$(have_digest "$s")"
      found=true
      break
    fi
  done

  if $found; then
    if [[ "${vendor_digest:-}" != "${system_digest:-}" ]]; then
      die "Alpha mismatch: vendor_dlkm and system bundle-content digests differ."
    fi
    echo "OK: vendor_dlkm and system bundle-content digests match."
    return 0
  fi

  die "Unable to determine vendor_dlkm or system identity; cannot verify alpha coupling."
}

main
