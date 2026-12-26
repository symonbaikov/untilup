import Core
import CoreGraphics
import CoreText
import Foundation
import Testing
@testable import Medal

@Suite struct MedalTests {
    /// Asked for by name, a typeface nobody has registered keeps the font service of the Mac waiting.
    private static let typeface: Bool = {
        let file = URL(filePath: #filePath).appending(path: "../../../../App/Fonts/Manrope.ttf").standardized
        return CTFontManagerRegisterFontsForURL(file as CFURL, .process, nil)
    }()

    init() { #expect(Self.typeface) }

    /// Every medal the app can give or promise has its still picture, and no picture is left over.
    @Test func everyMedalHasAPicture() throws {
        let assets = URL(filePath: #filePath).appending(path: "../../../../App/Assets.xcassets/Medals").standardized
        let drawn = try FileManager.default.contentsOfDirectory(atPath: assets.path()).filter { $0.hasSuffix(".imageset") }
        #expect(Set(drawn) == Set(Award.looks.map { $0.picture + ".imageset" }))
        let days: [Award] = [.bestDay(20000), .bestWeek(20001), .month(Month(year: 2031, number: 12))]
        for award in days { #expect(drawn.contains(award.picture + ".imageset")) }
    }

    /// The mesh is laid out from the middle: an outline seen twice in one direction would tear it.
    @Test(arguments: Award.looks) func theOutlineIsSeenFromTheMiddle(_ award: Award) {
        let design = MedalDesign(award), parts = design.parts(detail: 128)
        #expect(CGRect(x: -1, y: -1, width: 2, height: 2).insetBy(dx: -0.001, dy: -0.001).contains(design.outline.boundingBoxOfPath))
        #expect(parts.radius.allSatisfy { $0 > 0.7 && $0 < 1.2 })
        for (a, b) in zip(parts.radius, parts.radius.dropFirst()) { #expect(abs(a - b) < 0.02) }
    }

    /// The marks stand out of the field, and the longest number stays inside the rim.
    @Test(arguments: Award.looks) func theMarkStandsOut(_ award: Award) {
        let design = MedalDesign(award)
        let height = design.parts(detail: 256).front.height
        #expect(height.v.max()! > 0.1)
        for layer in design.front where layer.rise > 0 {
            #expect(design.outline.contains(CGPoint(x: layer.path.boundingBoxOfPath.minX, y: layer.path.boundingBoxOfPath.midY)))
            #expect(design.outline.contains(CGPoint(x: layer.path.boundingBoxOfPath.maxX, y: layer.path.boundingBoxOfPath.midY)))
        }
    }

    @Test func depthIsTheWayToTheEdge() {
        let depth = Raster.depth(Shape.circle(0, 0, 0.5), 256)
        #expect(abs(depth.at(0, 0) - 0.5) < 0.02)
        #expect(abs(depth.at(0.3, 0) - 0.2) < 0.02)
        #expect(depth.at(0.8, 0.8) == 0)
    }

    @Test func aHigherStepIsNeverABaserMetal() {
        for ladder in [Award.repSteps.map(Award.reps), Award.breakSteps.map(Award.breaks), Award.Climb.allCases.map(Award.climb), Award.Lift.allCases.map(Award.lift)] {
            let order = ladder.map { [MedalDesign.Tier.bronze, .silver, .gold].firstIndex(of: MedalDesign($0).tier)! }
            #expect(order == order.sorted())
            #expect(order.first == 0 && order.last == 2)
        }
    }
}
