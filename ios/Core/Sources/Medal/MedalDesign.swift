import Core
import CoreGraphics

/// What a medal looks like: its outline, its metal and what stands on it.
/// Its paths are never changed after they are made.
public struct MedalDesign: @unchecked Sendable {
    public enum Tier: Sendable {
        case bronze, silver, gold

        var metal: SIMD3<Float> {
            switch self {
            case .bronze: MedalColor.bronze
            case .silver: MedalColor.silver
            case .gold: MedalColor.gold
            }
        }
    }

    public let tier: Tier
    /// Not yet: the same medal, still without its shine.
    let earned: Bool
    /// 1 to 12: the field is enamelled in the colour of that month.
    let month: Int?
    let outline: CGPath
    let front: [Layer]

    public init(_ award: Award, earned: Bool = true) {
        let tier = Self.tier(award)
        var month: Int?
        let marks: [Layer]
        switch award {
        case .reps(let count):
            outline = Shape.regular(6, radius: 1, corner: 0.2)
            // Up and down again: that is a rep.
            marks = [
                Self.number(count, 0.5, width: 1.3),
                Layer(path: Shape.chevron(0, 0.55, width: 0.36), rise: 0.07, edge: .ridge(0.045)),
                Layer(path: Shape.chevron(0, -0.55, width: 0.36, turn: .pi), rise: 0.07, edge: .ridge(0.045)),
            ]
        case .breaks(let count):
            outline = Shape.circle(0, 0, 0.98)
            marks = count == 1
                ? [Layer(path: Shape.bolt(0, 0, height: 1.3), rise: 0.13, edge: .ridge(0.14))]
                : [
                    Layer(path: Shape.bolt(0, 0.33, height: 0.72), rise: 0.11, edge: .ridge(0.08)),
                    Self.number(count, 0.42, width: 1.1, y: -0.32),
                ]
        case .climb(let climb):
            // An arch, like a window with a view.
            let arch = CGMutablePath()
            arch.addArc(center: Shape.p(0, 0.14), radius: 0.82, startAngle: 0, endAngle: .pi, clockwise: false)
            arch.addArc(tangent1End: Shape.p(-0.82, -0.9), tangent2End: Shape.p(0, -0.9), radius: 0.2)
            arch.addArc(tangent1End: Shape.p(0.82, -0.9), tangent2End: Shape.p(0.82, 0.14), radius: 0.2)
            arch.closeSubpath()
            outline = arch
            marks = switch climb {
            case .eiffelTower: Shape.tower
            case .burjKhalifa: Shape.skyscraper
            case .montBlanc: Shape.montBlanc
            case .everest: Shape.everest
            }
        case .walk(let walk):
            outline = Shape.box(0, 0, 1.76, 1.76, corner: 0.5)
            marks = [Self.number(walk == .tenKilometres ? 10 : 21, 0.52, width: 1, y: 0.3)]
                + Shape.steps(-0.38).map { Layer(path: $0, rise: 0.08, edge: .round(0.05)) }
        case .lift(let lift):
            // An iron weight, as on old scales: wider below.
            outline = Shape.polygon([Shape.p(-0.66, 0.92), Shape.p(0.66, 0.92), Shape.p(0.96, -0.9), Shape.p(-0.96, -0.9)], corner: 0.24)
            marks = switch lift {
            case .car: Shape.car
            case .elephant: Shape.elephant
            case .brachiosaurus: Shape.brachiosaurus
            case .blueWhale: Shape.whale
            }
        case .month(let given):
            month = given.number
            outline = Shape.wavy(12, radius: 0.99, depth: 0.035)
            marks = [Self.number(given.number, 0.72, width: 0.9)]
                + (1...12).map { i in
                    // One stud for each month, and the medal's own is a big one.
                    let at = Shape.around(Double(i) / 12, 0.71), own = i == given.number
                    return Layer(path: Shape.circle(at.x, at.y, own ? 0.085 : 0.035), rise: own ? 0.09 : 0.04, edge: .round(own ? 0.08 : 0.03))
                }
        case .cleanWeek:
            outline = Shape.wavy(7, radius: 0.99, depth: 0.05)
            marks = [Layer(path: Shape.tick(0, 0.02, 0.84, width: 0.2), rise: 0.12, edge: .ridge(0.1))]
                + (0..<7).map { i in
                    let at = Shape.around(Double(i) / 7, 0.7)
                    return Layer(path: Shape.circle(at.x, at.y, 0.06), rise: 0.07, edge: .round(0.055))
                }
        case .fourWeeks:
            outline = Shape.wavy(4, radius: 0.99, depth: 0.09)
            marks = [Self.number(4, 0.7, width: 0.8)]
                + (0..<4).map { i in
                    let at = Shape.around(Double(i) / 4, 0.68)
                    return Layer(path: Shape.moved(Shape.box(0, 0, 0.3, 0.07, corner: 0.035), at.x, at.y, turn: -Double(i) * .pi / 2), rise: 0.07, edge: .round(0.03))
                }
        case .bestDay:
            outline = Shape.star(12, 1, 0.88, corner: 0.05)
            marks = [Layer(path: Shape.star(5, 0.68, 0.29, y: -0.03), rise: 0.15, edge: .ridge(0.2))]
        case .bestWeek:
            outline = Shape.star(12, 1, 0.88, corner: 0.05)
            marks = Shape.crown
        case .backAgain:
            outline = Shape.circle(0, 0, 0.98)
            marks = [Layer(path: Shape.comeback, rise: 0.11, edge: .ridge(0.085))]
        case .afterMeeting:
            outline = Shape.box(0, 0, 1.76, 1.76, corner: 0.5)
            marks = [
                Layer(path: Shape.bubble, rise: 0.09, edge: .round(0.05)),
                Layer(path: Shape.tick(0, 0.07, 0.5, width: 0.13), rise: -0.06, edge: .ridge(0.065)),
            ]
        case .firstRing:
            outline = Shape.circle(0, 0, 0.98)
            marks = Shape.bell
        case .lightning:
            // The sign for it stands on its corner.
            outline = Shape.regular(4, radius: 1.08, corner: 0.3)
            marks = [Layer(path: Shape.bolt(0, 0, height: 1.22), rise: 0.15, edge: .ridge(0.13))]
        case .inSpite:
            outline = Shape.regular(5, radius: 1.04, corner: 0.2)
            marks = Shape.through
        case .allInOne:
            outline = Shape.wavy(3, radius: 0.96, depth: 0.07)
            marks = Shape.three
        case .dayOff:
            outline = Shape.wavy(16, radius: 0.98, depth: 0.028)
            marks = Shape.sun
        case .overcoming:
            // Seven points for seven days.
            outline = Shape.star(7, 1, 0.8, corner: 0.09)
            marks = Shape.globe
        case .ahead:
            outline = Shape.regular(8, radius: 1, corner: 0.12, turned: 1 / 16)
            marks = [-0.2, 0.2].map {
                Layer(path: Shape.chevron($0, 0, width: 0.8, turn: -.pi / 2, stroke: 0.19), rise: 0.12, edge: .ridge(0.095))
            }
        }
        self.tier = tier
        self.earned = earned
        self.month = month
        front = Self.ground(tier, enamel: month != nil, plate: award.hasNumber) + marks
    }

    static func tier(_ award: Award) -> Tier {
        switch award {
        case .reps(let count): count < 1000 ? .bronze : count < 5000 ? .silver : .gold
        case .breaks(let count): count < 100 ? .bronze : count < 1000 ? .silver : .gold
        case .climb(.eiffelTower), .walk(.tenKilometres), .lift(.car), .backAgain, .afterMeeting, .dayOff: .bronze
        case .climb(.burjKhalifa), .climb(.montBlanc), .walk(.halfMarathon), .inSpite, .allInOne, .lift(.elephant), .lift(.brachiosaurus), .cleanWeek, .firstRing, .ahead, .bestDay: .silver
        case .climb(.everest), .lift(.blueWhale), .lightning, .overcoming, .fourWeeks, .bestWeek, .month: .gold
        }
    }

    /// Gold has rays under its mark. A number stands on a smooth plate, or nobody could read it.
    private static func ground(_ tier: Tier, enamel: Bool, plate: Bool) -> [Layer] {
        guard tier == .gold, !enamel else { return [] }
        let rays = CGMutablePath(), count = 40
        for i in 0..<count {
            let part = Double(i) / Double(count), wide = 0.25 / Double(count)
            rays.addLines(between: [Shape.around(part, 0.1), Shape.around(part - wide, 1.2), Shape.around(part + wide, 1.2)])
            rays.closeSubpath()
        }
        let free = plate ? rays.normalized(using: .winding).subtracting(Shape.circle(0, 0, 0.7)) : rays
        return [Layer(path: free, rise: -0.02, edge: .ridge(0.05))]
    }

    private static func number(_ value: Int, _ height: Double, width: Double, y: Double = 0) -> Layer {
        let thin = Shape.text(String(value), height: height, width: width - 0.04, y: y)
        // Bolder than the typeface goes: a medal is looked at from afar.
        let bold = thin.union(thin.copy(strokingWithWidth: 0.04, lineCap: .round, lineJoin: .round, miterLimit: 4))
        return Layer(path: bold, rise: 0.11, edge: .ridge(0.07))
    }

    /// The slow part of making a model, away from the main thread. `lines` are engraved on the back.
    public func parts(back lines: [String] = [], detail n: Int = 1024) -> MedalModel.Parts {
        var back = [Layer(path: Shape.bolt(0, lines.isEmpty ? 0 : 0.36, height: lines.isEmpty ? 1 : 0.5), rise: 0.07, edge: .ridge(0.06))]
        for (i, line) in lines.enumerated() {
            back.append(Layer(path: Shape.text(line, height: 0.15, width: 1.2, y: -0.1 - 0.26 * Double(i), weight: 700), rise: 0.04, edge: .round(0.012)))
        }
        return MedalModel.Parts(
            outline: outline, front: front, back: back, metal: earned ? tier.metal : MedalColor.blank,
            enamel: month.map { earned ? MedalColor.enamel[$0 - 1] : MedalColor.blankEnamel }, n: n)
    }
}

extension Award {
    fileprivate var hasNumber: Bool {
        switch self {
        case .reps, .breaks, .fourWeeks: true
        default: false
        }
    }

    /// The name of its still picture. Months of all years, and records of all days, look the same.
    public var picture: String {
        switch self {
        case .month(let month): "month_\(month.number)"
        case .bestDay: "best_day"
        case .bestWeek: "best_week"
        default: code
        }
    }

    /// One of each look.
    public static let looks: [Award] =
        repSteps.map(Award.reps) + breakSteps.map(Award.breaks) + Climb.allCases.map(Award.climb) + Walk.allCases.map(Award.walk)
        + Lift.allCases.map(Award.lift)
        + [.cleanWeek, .fourWeeks, .bestDay(0), .bestWeek(0), .backAgain, .afterMeeting, .firstRing, .ahead, .lightning, .inSpite, .allInOne, .dayOff, .overcoming]
        + (1...12).map { .month(Month(year: 2026, number: $0)) }
}
