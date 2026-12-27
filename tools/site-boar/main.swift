// Writes how the boar moves, for the site. See record.sh.
import CoreGraphics
import Foundation

/// Only those whose things site/boar.js can draw.
let stories: [Story] = [.dash, .squat, .pushup, .roll, .headspin, .tailchase, .clap, .poof, .tiny, .afar, .hiccup, .globe]
let reach = 400.0
let kinds: [Prop.Kind] = [.dust, .spark, .ember, .drop, .star, .bubble, .shock, .crater, .dirt, .earth]
/// Lengths and degrees to a hundredth, everything else to a thousandth.
let fine: Set<BoarPose.Part> = [.edge, .squash, .eyes, .mood, .mouth, .blush, .flame, .fire, .glow, .turn, .near]

/// Each number as the step from the one before. One that never changes stands alone.
func steps(_ values: [Double], _ scale: Double) -> Any {
    let whole = values.map { Int(($0 * scale).rounded()) }
    guard Set(whole).count > 1 else { return whole[0] }
    return [whole[0]] + zip(whole, whole.dropFirst()).map { $1 - $0 }
}

/// A thing followed from picture to picture, so that the page can draw what lies between.
struct Followed {
    let start: Int
    var seen: [Prop]
    func guess() -> CGPoint {
        let a = seen.last!.at
        guard seen.count > 1 else { return a }
        let b = seen[seen.count - 2].at
        return CGPoint(x: 2 * a.x - b.x, y: 2 * a.y - b.y)
    }
}

var all: [String: Any] = [:]
for story in stories {
    // The last push-ups under the Earth take a tenth of a second.
    let fps = story == .globe ? 60.0 : 30
    let script = story.script, count = Int((script.length * fps).rounded()) + 1
    var poses: [BoarPose] = [], open: [Followed] = [], done: [Followed] = []
    for i in 0..<count {
        let time = Double(i) / fps, pose = script.pose(at: time, reach: reach, calm: 0)
        poses.append(pose)
        var left = script.props(time, pose, reach).filter { $0.opacity > 0.01 && $0.size > 0.01 }, next: [Followed] = []
        for var thing in open {
            let guess = thing.guess(), last = thing.seen.last!
            let fits = left.indices.filter { left[$0].kind == last.kind && left[$0].isBehind == last.isBehind }
                .map { ($0, hypot(left[$0].at.x - guess.x, left[$0].at.y - guess.y) + 30 * abs(left[$0].size - last.size) + 0.1 * abs(left[$0].turn - last.turn)) }
                .min { $0.1 < $1.1 }
            if let (at, far) = fits, far < (last.kind == .earth ? 900 : 45) {
                thing.seen.append(left.remove(at: at))
                next.append(thing)
            } else { done.append(thing) }
        }
        open = next + left.map { Followed(start: i, seen: [$0]) }
    }
    done += open
    done.sort { $0.start < $1.start }
    var parts: [String: Any] = [:]
    for part in BoarPose.Part.allCases {
        let values = poses.map { $0[part] - BoarPose.rest[part] }
        if values.contains(where: { abs($0) > 0.0004 }) { parts["\(part)"] = steps(values, fine.contains(part) ? 1000 : 100) }
    }
    var things: [[Any]] = []
    for f in done {
        let first = f.seen[0]
        guard let kind = kinds.firstIndex(of: first.kind) else { fatalError("\(story): the page cannot draw \(first.kind)") }
        var columns: [([Double], Double)] = [
            (f.seen.map { $0.at.x }, 10), (f.seen.map { $0.at.y }, 10), (f.seen.map { $0.size }, 100), (f.seen.map { $0.turn }, 10),
            (f.seen.map { $0.opacity }, 100), (f.seen.map { $0.width }, 100),
        ]
        if first.kind == .earth { columns += [(f.seen.map { $0.bend }, 1000), (f.seen.map { $0.flap }, 100)] }
        var row: [Any] = [kind, first.isBehind ? 1 : 0, f.start, f.seen.count]
        for (values, scale) in columns { row.append(steps(values, scale)) }
        things.append(row)
    }
    all[story.rawValue] = ["fps": fps, "length": script.length, "parts": parts, "things": things]
}
let file: [String: Any] = ["kinds": kinds.map { "\($0)" }, "stories": all]
FileHandle.standardOutput.write(try JSONSerialization.data(withJSONObject: file, options: [.sortedKeys]))
