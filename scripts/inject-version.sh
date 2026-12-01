#!/usr/bin/env bash
set -euo pipefail

VERSION="$1"

for file in modules/*/locals.tf; do
  tmp="$(mktemp)"
  sed -E "s/(upwind_version[[:space:]]*=[[:space:]]*)\"[^\"]*\"/\1\"TF-${VERSION}\"/" "$file" > "$tmp"
  mv "$tmp" "$file"
done
