#!/bin/sh
# Writes the Google Play feature graphic into the Android repo.
cd "$(dirname "$0")/../.." || exit 1
BIN="${TMPDIR:-/tmp}/lahlah-yoga-feature"
swiftc -parse-as-library -O -o "$BIN" Sources/Motion/*.swift scripts/icon/feature.swift &&
  "$BIN" "${1:-../../Android/lahlahyogaapp/store/assets/feature-1024x500.png}"
