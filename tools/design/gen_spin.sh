#!/bin/bash
# Draws a medal from all sides with the app's own 3D model, six by six on one sheet, for the site: site/pictures/medal-spin.avif.
# usage: tools/design/gen_spin.sh [medal]
set -euo pipefail
cd "$(dirname "$0")/../../ios/Core"
medal="${1:-overcoming}"; side=320
swift build --product MedalShots 2>&1 | tail -1
shots="$(swift build --show-bin-path)/MedalShots"; work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
seq 0 35 | xargs -P 5 -I% sh -c 'YAW=$(echo "scale=6; -0.3 + % * 6.2831853 / 36" | bc) "$0" ../App/Fonts/Manrope.ttf "$1/%" "$2" "$3" ' "$shots" "$work" $side "$medal"
cat > "$work/sheet.swift" <<'S'
import AppKit
import UniformTypeIdentifiers
let a = CommandLine.arguments, side = Int(a[3])!
let c = CGContext(data: nil, width: 6 * side, height: 6 * side, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
for i in 0..<36 {
    let one = NSBitmapImageRep(data: try! Data(contentsOf: URL(filePath: "\(a[1])/\(i)/\(a[4]).imageset/medal.png")))!.cgImage!
    c.draw(one, in: CGRect(x: i % 6 * side, y: (5 - i / 6) * side, width: side, height: side))
}
let to = CGImageDestinationCreateWithURL(URL(filePath: a[2]) as CFURL, UTType("public.avif")!.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(to, c.makeImage()!, [kCGImageDestinationLossyCompressionQuality: 0.6] as CFDictionary)
guard CGImageDestinationFinalize(to) else { fatalError("no sheet") }
S
swift "$work/sheet.swift" "$work" "$PWD/../../site/pictures/medal-spin.avif" $side "$medal"
ls -l ../../site/pictures/medal-spin.avif | awk '{print $5, "bytes"}'
