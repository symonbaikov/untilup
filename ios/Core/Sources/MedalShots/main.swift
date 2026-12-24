// Draws still pictures of medals.  usage: MedalShots list | MedalShots <font> <asset folder> <pixels> <name>...
// To look at one from another side: YAW=0.7 PITCH=0 BACK=24.12.2026 BLANK=1
import Core
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import Medal
import UniformTypeIdentifiers

let args = CommandLine.arguments, look = ProcessInfo.processInfo.environment
guard args.count > 4 else {
    for award in Award.looks { print(award.picture) }
    exit(0)
}
CTFontManagerRegisterFontsForURL(URL(filePath: args[1]) as CFURL, .process, nil)
let folder = URL(filePath: args[2], directoryHint: .isDirectory), side = Int(args[3])!
let stage = try Stage()
for award in Award.looks where args[4...].contains(award.picture) {
    let design = MedalDesign(award, earned: look["BLANK"] == nil)
    stage.show(try MedalModel(design.parts(back: look["BACK"].map { [$0] } ?? [])))
    stage.turn(yaw: look["YAW"].flatMap(Float.init) ?? Stage.yaw, pitch: look["PITCH"].flatMap(Float.init) ?? Stage.pitch)
    let set = folder.appending(path: "\(award.picture).imageset")
    try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
    try #"{"images": [{"filename": "medal.png", "idiom": "universal", "scale": "3x"}], "info": {"author": "gen_medals.sh", "version": 1}}"#
        .appending("\n").write(to: set.appending(path: "Contents.json"), atomically: true, encoding: .utf8)
    // Drawn large and made smaller: the finest grooves would flicker otherwise.
    let large = try await stage.picture(side * 3)
    let c = CGContext(
        data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.interpolationQuality = .high
    c.draw(large, in: CGRect(x: 0, y: 0, width: side, height: side))
    let file = CGImageDestinationCreateWithURL(set.appending(path: "medal.png") as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(file, c.makeImage()!, nil)
    guard CGImageDestinationFinalize(file) else { fatalError("could not write \(award.picture)") }
}
