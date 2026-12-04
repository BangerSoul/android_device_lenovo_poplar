#!/usr/bin/env bash
# Configure persistent ccache backed by Namespace's default 20 GB Cache Volume.
set -euo pipefail

CCACHE_EXEC_PATH="$(command -v ccache || true)"
if [ -z "$CCACHE_EXEC_PATH" ]; then
  echo "WARN: ccache binary not found; skipping persistent ccache"
  exit 0
fi

mkdir -p "$HOME/.ccache"
CCACHE_TARGET="$(readlink -f "$HOME/.ccache")"
if [ -d /cache ] && ! mountpoint -q "$HOME/.ccache" 2>/dev/null && [ "$CCACHE_TARGET" = "$HOME/.ccache" ]; then
  mkdir -p /cache/ccache
  CCACHE_TARGET="/cache/ccache"
fi

if [ -d /cache ] || mountpoint -q "$HOME/.ccache" 2>/dev/null || [ "$CCACHE_TARGET" != "$HOME/.ccache" ]; then
  mkdir -p "$CCACHE_TARGET"
  CCACHE_DIR="$CCACHE_TARGET" "$CCACHE_EXEC_PATH" -M 15G
  CCACHE_DIR="$CCACHE_TARGET" "$CCACHE_EXEC_PATH" -o compression=true
  CCACHE_DIR="$CCACHE_TARGET" "$CCACHE_EXEC_PATH" -z
  CCACHE_DIR="$CCACHE_TARGET" "$CCACHE_EXEC_PATH" -s
  {
    echo "USE_CCACHE=1"
    echo "CCACHE_EXEC=$CCACHE_EXEC_PATH"
    echo "CCACHE_DIR=$CCACHE_TARGET"
  } >> "$GITHUB_ENV"
  df -h / /cache /namespace/scratch 2>/dev/null || df -h
else
  echo "WARN: Namespace /cache volume not attached; leaving USE_CCACHE unset"
fi
