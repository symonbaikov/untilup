// The boar of the app and the boar of the site, side by side. See compare.sh.
import AppKit
import SwiftUI
import WebKit

extension Color {
    init(light: Int, dark _: Int) { self.init(.sRGB, red: Double(light >> 16 & 255) / 255, green: Double(light >> 8 & 255) / 255, blue: Double(light & 255) / 255) }
}

let address = CommandLine.arguments[1], out = CommandLine.arguments[2]
let looks: [(Story, Double)] = [
    (.dash, 0.45), (.dash, 1.5), (.squat, 1.2), (.pushup, 1.7), (.roll, 0.55), (.headspin, 1.6), (.tailchase, 1.4), (.clap, 1.4), (.poof, 1.3), (.tiny, 1.8), (.afar, 1.2), (.hiccup, 1.9),
    (.globe, 0.4), (.globe, 0.5667), (.globe, 1.1), (.globe, 2.25), (.globe, 2.75), (.globe, 3.0), (.globe, 5.6),
]
// Wide enough for the reach the moves were recorded with, or people who run in would stand elsewhere.
let size = CGSize(width: 530, height: 400), side = 240.0

func pixels(_ image: CGImage) -> [UInt8] {
    var all = [UInt8](repeating: 0, count: Int(size.width * size.height) * 4)
    let c = CGContext(data: &all, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: Int(size.width) * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(CGColor(gray: 1, alpha: 1)); c.fill(CGRect(origin: .zero, size: size))
    c.interpolationQuality = .high
    c.draw(image, in: CGRect(origin: .zero, size: size))
    return all
}

@main struct Compare {
    @MainActor static func main() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let web = WKWebView(frame: CGRect(origin: .zero, size: size))
        web.load(URLRequest(url: URL(string: address)!))
        try await Task.sleep(for: .seconds(2))
        var worst = 0.0
        for (story, time) in looks {
            let frame = story.script.pose(at: time, reach: 400, calm: 0)
            let view = Boar(pose: frame, props: story.script.props(time, frame, 400), time: 3, side: side, under: 20).frame(width: size.width, height: size.height).background(.white)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            let app = renderer.cgImage!
            _ = try await web.callAsyncJavaScript(
                "const m = await import('./boar.js'); const s = (await m.loadMoves())[name]; const n = m.moment(s, time); if (time > s.length) m.breathe(n.pose, -9); m.draw(document.getElementById('c'), { ...n, time: 3, side: 240, below: 20 }); return 1",
                arguments: ["name": story.rawValue, "time": time], contentWorld: .page)
            try await Task.sleep(for: .milliseconds(120))
            let shot = try await web.takeSnapshot(configuration: nil)
            let page = shot.cgImage(forProposedRect: nil, context: nil, hints: nil)!
            let a = pixels(app), b = pixels(page)
            var off = 0
            for i in stride(from: 0, to: a.count, by: 4) where (0..<3).contains(where: { abs(Int(a[i + $0]) - Int(b[i + $0])) > 48 }) { off += 1 }
            let part = 100 * Double(off) / Double(a.count / 4)
            worst = max(worst, part)
            print("\(story) \(time): \(String(format: "%.2f", part)) % of the picture differ")
            let both = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width) * 2, pixelsHigh: Int(size.height), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
            let c = NSGraphicsContext(bitmapImageRep: both)!.cgContext
            c.draw(app, in: CGRect(origin: .zero, size: size)); c.draw(page, in: CGRect(origin: CGPoint(x: size.width, y: 0), size: size))
            try both.representation(using: .png, properties: [:])!.write(to: URL(filePath: "\(out)/\(story)-\(time).png"))
        }
        // Edges are smoothed in another way, and between two recorded pictures he may be a hair off.
        print(worst < 1 ? "the same boar" : "NOT the same boar")
        exit(worst < 1 ? 0 : 1)
    }
}
