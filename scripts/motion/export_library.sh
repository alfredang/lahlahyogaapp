#!/bin/sh
# Copies the content of the iOS app (poses, flows and demos) into the Android app's assets.
cd "$(dirname "$0")/../.." || exit 1
OUT="${1:-../../Android/lahlahyogaapp/app/src/main/assets}"
DIR="$(mktemp -d)"
cat > "$DIR/export.swift" <<'SWIFT'
import Foundation
@main struct Export {
    struct Content: Encodable { let poses: [Pose], sequences: [YogaSequence] }
    static func main() throws {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes]
        FileHandle.standardOutput.write(try encoder.encode(Content(poses: YogaLibrary.poses, sequences: YogaLibrary.sequences)))
    }
}
SWIFT
swiftc -parse-as-library -o "$DIR/export" Sources/Motion/Motion.swift Sources/Motion/MotionLibrary.swift Sources/Models/Yoga.swift "$DIR/export.swift" &&
  "$DIR/export" > "$OUT/library.json" && cp Resources/motions.json "$OUT/" && echo "Exported to $OUT"
rm -rf "$DIR"
