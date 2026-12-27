#!/bin/sh
# Contact sheet of the demos, drawn by the app's own renderer. See sheet.swift.
cd "$(dirname "$0")/../.." || exit 1
BIN="${TMPDIR:-/tmp}/lahlah-yoga-sheet"
swiftc -parse-as-library -O -o "$BIN" Sources/Motion/*.swift scripts/motion/sheet.swift && "$BIN" "$@"
