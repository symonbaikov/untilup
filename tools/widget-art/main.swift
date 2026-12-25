// Draws the pictures of the widget. See draw.sh.
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

struct Picture: View {
    let scene: Scene, size: CGSize
    var boar = true
    var body: some View {
        Canvas { c, _ in
            c.clip(to: Path(CGRect(origin: .zero, size: size)))
            scene.draw(c, size, boar)
            // Darker at the top left: white words stand there.
            var dark = c
            dark.blendMode = .multiply
            dark.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .radialGradient(
                    Gradient(colors: size.isWide ? [rgb(0x827D98), rgb(0xACA8C0), .white] : [rgb(0x716C88), rgb(0x9A95AE), .white]), center: at(20, 10), startRadius: 0, endRadius: size.isWide ? 230 : 150))
        }
        .frame(width: size.width, height: size.height)
    }
}

@MainActor func image(_ view: some View, scale: CGFloat) -> CGImage {
    let renderer = ImageRenderer(content: view)
    renderer.scale = scale
    renderer.isOpaque = true
    return renderer.cgImage!
}

func write(_ image: CGImage, _ url: URL, _ type: UTType, quality: Double = 1) {
    try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let out = CGImageDestinationCreateWithURL(url as CFURL, type.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(out, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
    guard CGImageDestinationFinalize(out) else { fatalError("could not write \(url.path)") }
}

/// The large widget goes on below the picture, in the colour of its lower edge or in the one the scene names.
/// White words stand on it, so it is made dark enough for them.
func ground(_ scene: Scene, _ image: CGImage) -> [Double] {
    var c = scene.ground.map { [Double($0 >> 16 & 255) / 255, Double($0 >> 8 & 255) / 255, Double($0 & 255) / 255] } ?? edge(image)
    func light(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
    while 1.05 / (0.2126 * light(c[0]) + 0.7152 * light(c[1]) + 0.0722 * light(c[2]) + 0.05) < 7 { c = c.map { $0 * 0.96 } }
    return c
}

private func edge(_ image: CGImage) -> [Double] {
    var pixel = [UInt8](repeating: 0, count: 4)
    let c = CGContext(
        data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    c.interpolationQuality = .medium
    c.draw(image.cropping(to: CGRect(x: 0, y: image.height - 6, width: image.width, height: 6))!, in: CGRect(x: 0, y: 0, width: 1, height: 1))
    return pixel.prefix(3).map { Double($0) / 255 }
}

func text(_ json: String, _ url: URL) throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data((json + "\n").utf8).write(to: url)
}

let info = "\"info\": {\"author\": \"tools/widget-art\", \"version\": 1}"
let small = CGSize(width: 170, height: 170), wide = CGSize(width: 364, height: 170)

/// draw <Art.xcassets>            all pictures, for the widget
/// draw sheet <folder> [names]    one page with all of them, to look at
try MainActor.assumeIsolated {
    if CommandLine.arguments[1] == "sheet" {
        let folder = URL(filePath: CommandLine.arguments[2]), names = CommandLine.arguments.dropFirst(3)
        let some = scenes.filter { names.isEmpty || names.contains($0.name) }
        // Small ones with a time over them, to see what it covers.
        let sheet = VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(stride(from: 0, to: some.count, by: 4)), id: \.self) { i in
                HStack(spacing: 8) {
                    ForEach(some[i..<min(i + 4, some.count)], id: \.name) { scene in
                        Picture(scene: scene, size: small).overlay(alignment: .topLeading) {
                            Text(verbatim: "10:45").font(.system(size: 32, weight: .heavy)).foregroundStyle(.white).padding(.leading, 16).padding(.top, 34)
                        }
                        .clipShape(.rect(cornerRadius: 22))
                    }
                }
            }
            ForEach(Array(stride(from: 0, to: some.count, by: 2)), id: \.self) { i in
                HStack(spacing: 8) {
                    ForEach(some[i..<min(i + 2, some.count)], id: \.name) { Picture(scene: $0, size: wide).clipShape(.rect(cornerRadius: 22)) }
                }
            }
        }
        write(image(sheet.padding(8).background(.white), scale: 2), folder.appending(path: "sheet.png"), .png)
        return
    }
    let set = URL(filePath: CommandLine.arguments[1])
    try? FileManager.default.removeItem(at: set)
    try text("{\(info)}", set.appending(path: "Contents.json"))
    for scene in scenes {
        for boar in scene.alsoEmpty ? [true, false] : [true] {
            let name = scene.name + (boar ? "" : "-empty")
            for (size, shape) in [(small, "small"), (wide, "wide")] {
                let picture = image(Picture(scene: scene, size: size, boar: boar), scale: 3), folder = set.appending(path: "\(name)-\(shape).imageset")
                // Not HEIC: Xcode adds an unpacked copy of each for older phones, and the app grows by 8 MB.
                write(picture, folder.appending(path: "\(name).jpg"), .jpeg, quality: 0.86)
                try text("{\"images\": [{\"filename\": \"\(name).jpg\", \"idiom\": \"universal\", \"scale\": \"3x\"}], \(info)}", folder.appending(path: "Contents.json"))
                guard shape == "wide" else { continue }
                let rgb = zip(["red", "green", "blue"], ground(scene, picture)).map { "\"\($0)\": \"\(String(format: "%.3f", $1))\"" }.joined(separator: ", ")
                try text(
                    "{\"colors\": [{\"color\": {\"color-space\": \"srgb\", \"components\": {\(rgb), \"alpha\": \"1.000\"}}, \"idiom\": \"universal\"}], \(info)}",
                    set.appending(path: "\(name)-ground.colorset/Contents.json"))
            }
        }
    }
}
