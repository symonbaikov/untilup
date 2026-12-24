// Draws the Untilup mark: a black bolt on orange. Our own shape, no SF Symbol. Colours from tokens.json.
//  usage: swift tools/icon/gen_icon.swift .
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let root = URL(filePath: CommandLine.arguments[1])
let tokens = try JSONSerialization.jsonObject(with: Data(contentsOf: root.appending(path: "tools/design/tokens.json"))) as! [String: Any]
let colors = tokens["color"] as! [String: Any]
let orange = colors["accent"] as! String, black = colors["on-accent"] as! String

// On a 1024 grid, y down. Half a turn puts the bolt onto itself, so it sits in the middle.
let half: [(Double, Double)] = [(652, 150), (292, 572), (486, 572)]
let bolt = half + half.map { (1024 - $0.0, 1024 - $0.1) }
let corner = 28.0

func color(_ hex: String) -> CGColor {
    let v = Int(hex.dropFirst(), radix: 16)!
    return CGColor(srgbRed: Double(v >> 16) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255, alpha: 1)
}

func png(_ path: String, _ size: Int, ground: String, mark: String) throws {
    let c = CGContext(  // no alpha channel: the App Store refuses one
        data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    c.setFillColor(color(ground))
    c.fill(CGRect(x: 0, y: 0, width: size, height: size))
    c.scaleBy(x: Double(size) / 1024, y: -Double(size) / 1024)
    c.translateBy(x: 0, y: -1024)
    c.addLines(between: bolt.map { CGPoint(x: $0.0, y: $0.1) })
    c.closePath()
    c.setFillColor(color(mark))
    c.setStrokeColor(color(mark))
    c.setLineWidth(corner)
    c.setLineJoin(.round)
    c.drawPath(using: .fillStroke)
    let url = root.appending(path: path)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let out = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(out, c.makeImage()!, nil)
    guard CGImageDestinationFinalize(out) else { fatalError("could not write \(path)") }
}

let set = "ios/App/Assets.xcassets/AppIcon.appiconset/"
try png(set + "icon.png", 1024, ground: orange, mark: black)
try png(set + "icon-dark.png", 1024, ground: "#111110", mark: orange)
try png(set + "icon-tinted.png", 1024, ground: "#000000", mark: "#ffffff")  // the system colours it
for size in [16, 32, 180] { try png("tools/icon/favicon-\(size).png", size, ground: orange, mark: black) }

func image(_ file: String, _ look: String?) -> String {
    let appearance = look.map { ", \"appearances\": [{\"appearance\": \"luminosity\", \"value\": \"\($0)\"}]" } ?? ""
    return "{\"filename\": \"\(file)\", \"idiom\": \"universal\", \"platform\": \"ios\", \"size\": \"1024x1024\"\(appearance)}"
}
try """
{
  "images": [
    \([image("icon.png", nil), image("icon-dark.png", "dark"), image("icon-tinted.png", "tinted")].joined(separator: ",\n    "))
  ],
  "info": {"author": "gen_icon.swift", "version": 1}
}

""".write(to: root.appending(path: set + "Contents.json"), atomically: true, encoding: .utf8)
let points = bolt.map { "\(Int($0.0)),\(Int($0.1))" }.joined(separator: " ")
try """
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" role="img" aria-label="Untilup">
  <rect width="1024" height="1024" fill="\(orange)"/>
  <polygon points="\(points)" fill="\(black)" stroke="\(black)" stroke-width="\(Int(corner))" stroke-linejoin="round"/>
</svg>

""".write(to: root.appending(path: "tools/icon/icon.svg"), atomically: true, encoding: .utf8)
print("wrote the icon set, favicons and icon.svg")
