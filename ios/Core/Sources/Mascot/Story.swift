import CoreGraphics
import Foundation

/// What the boar does. Each is a small story of its own: docs/boar.md.
public enum Story: String, CaseIterable, Sendable {
    // Which goes with which exercise: Casting.swift.
    case dash, squat, pushup, chase
    // For something special, `trot` aside.
    case trot, lift, rekindle, bolt, perfect, snow, rocket, bar, meteor, rock, peak, road, record, town
    // A push-up with somebody on his back: medals for push-ups.
    case car, elephant, longneck, whale
    // For a quick start.
    case thunder
    /// A medal for seven days of push-ups, each day quicker and easier.
    case globe
    // The others.
    case header, balloon, butterfly, apple, bush, puddle, glass, afar, roll, backrub
    case tailchase, dance, skate, trampoline, circus, wake, papers, juggle, star, rope
    case bubbles, cannon, ring, bowling, drums, gift, popcorn, toast, candles, fireworks, wheel, clock
    case kite, seesaw, snowball, sled, rain, rainbow, cloud, dandelion, mushroom
    case flower, bee, snail, frog, bird, dig, turnip, pinwheel, nut
    case chair, laptop, finish, podium, cartwheel, headspin, moonwalk, curtain, tiptoe, hiccup, banana
    case pogo, unicycle, hotair, windy, poof, peek, tiny, tower, feather, surf
    // The exercise once more: squats, push-ups, a walk.
    case upright, log, planes, pump
    case clap, onefoot, stack, quake
    case leaves, stones, hurdles, tightrope, hopscotch, stairs
    // On Today.
    case sleep, thaw
    /// Before the phone asks for the calendar.
    case meeting

    /// Then he only stands there and breathes.
    public var length: Double { script.length }
    public var isLoop: Bool { script.isLoop }

    /// When the new medal comes to rest over him. It goes with what he does, and the fanfare with it.
    public var medalLands: Double {
        switch self {
        case .meteor: 1.9
        case .rock: 2.28
        case .peak: 2.75
        case .road: 2.75
        case .record: 2.2
        case .town: 2.26
        case .car, .elephant, .longneck, .whale: 2.56
        case .thunder: 2.48
        case .globe: 3.24
        case .rekindle: 1.86
        default: 0.8
        }
    }

    /// A blow that shakes the screen, and the medal flies out from there.
    public struct Blow: Sendable {
        public let time: Double
        /// From his feet, in heights of the boar: to the right, and up.
        public let x: Double, y: Double
        /// A smaller one before it.
        public var first: Double?
    }

    /// nil: the medal comes from above.
    public var blow: Blow? {
        switch self {
        case .meteor: Blow(time: 0.95, x: 0, y: 0)
        case .rock: Blow(time: 1.6, x: 0.69, y: 0.5, first: 0.5)
        case .peak: Blow(time: 2.04, x: 0.59, y: 0.4, first: 1.55)
        case .road: Blow(time: 2.12, x: 0.47, y: 0.25, first: 1.72)
        case .record: Blow(time: 1.14, x: 0, y: 1.38, first: 0.66)
        case .town: Blow(time: 1.7, x: 0, y: 1.72, first: 1.28)
        case .globe: Blow(time: 2.78, x: 0, y: 1.6, first: 0.5)
        case .thunder: Blow(time: 1.88, x: 0.27, y: 0.75, first: 0.6)
        case .car, .elephant, .longneck, .whale: Blow(time: 2, x: 0, y: 1.1, first: 0.56)
        default: nil
        }
    }

    /// Seconds he goes on breathing. After that nothing moves, and nothing costs power.
    public static let idle = 24.0
    public var end: Double { (isLoop ? 0 : length) + Self.idle }

    /// Everything to draw at this time. `reach` is how far from the middle he is out of sight; `mane` how high it
    /// stands in this story, 1 being as he was drawn.
    public func frame(at time: Double, reach: Double, mane: Double = 1) -> (pose: BoarPose, props: [Prop]) {
        let script = script, calm = 1 - ramp(time, end - 1.5, end)
        let time = isLoop ? time.truncatingRemainder(dividingBy: length) : time
        var pose = script.pose(at: time, reach: reach, calm: calm)
        let props = script.props(time, pose, reach)
        pose[.flame] *= mane
        return (pose, props)
    }

    /// One picture for all of it.
    public func picture(mane: Double = 1) -> (pose: BoarPose, props: [Prop]) {
        frame(at: script.still, reach: 400, mane: mane)
    }

    private static let scripts: [Story: Script] = Dictionary(uniqueKeysWithValues: allCases.map { ($0, $0.write()) })
    var script: Script { Self.scripts[self]! }

    private func write() -> Script {
        switch self {
        case .dash: Self.dash()
        case .squat: Self.squat()
        case .pushup: Self.pushup()
        case .chase: Self.chase()
        case .trot: Self.trot()
        case .lift: Self.lift()
        case .rekindle: Self.rekindle()
        case .bolt: Self.bolt()
        case .perfect: Self.perfect()
        case .snow: Self.snow()
        case .rocket: Self.rocket()
        case .bar: Self.bar()
        case .meteor: Self.meteor()
        case .rock: Self.rock()
        case .peak: Self.peak()
        case .road: Self.road()
        case .record: Self.record()
        case .town: Self.town()
        case .car: Self.heavy(.car)
        case .elephant: Self.heavy(.elephant)
        case .longneck: Self.heavy(.longneck)
        case .whale: Self.heavy(.whale)
        case .thunder: Self.thunder()
        case .globe: Self.globe()
        case .header: Self.header()
        case .balloon: Self.balloon()
        case .butterfly: Self.butterfly()
        case .apple: Self.apple()
        case .bush: Self.bush()
        case .puddle: Self.puddle()
        case .glass: Self.glass()
        case .afar: Self.afar()
        case .roll: Self.roll()
        case .backrub: Self.backrub()
        case .tailchase: Self.tailchase()
        case .dance: Self.dance()
        case .skate: Self.skate()
        case .trampoline: Self.trampoline()
        case .circus: Self.circus()
        case .wake: Self.wake()
        case .papers: Self.papers()
        case .juggle: Self.juggle()
        case .star: Self.star()
        case .rope: Self.rope()
        case .upright: Self.upright()
        case .log: Self.log()
        case .clap: Self.clap()
        case .onefoot: Self.onefoot()
        case .leaves: Self.leaves()
        case .stones: Self.stones()
        case .bubbles: Self.bubbles()
        case .cannon: Self.cannon()
        case .ring: Self.ring()
        case .bowling: Self.bowling()
        case .drums: Self.drums()
        case .gift: Self.gift()
        case .popcorn: Self.popcorn()
        case .toast: Self.toast()
        case .candles: Self.candles()
        case .fireworks: Self.fireworks()
        case .wheel: Self.wheel()
        case .clock: Self.clock()
        case .kite: Self.kite()
        case .seesaw: Self.seesaw()
        case .snowball: Self.snowball()
        case .sled: Self.sled()
        case .rain: Self.rain()
        case .rainbow: Self.rainbow()
        case .cloud: Self.cloud()
        case .dandelion: Self.dandelion()
        case .mushroom: Self.mushroom()
        case .flower: Self.flower()
        case .bee: Self.bee()
        case .snail: Self.snail()
        case .frog: Self.frog()
        case .bird: Self.bird()
        case .dig: Self.dig()
        case .turnip: Self.turnip()
        case .pinwheel: Self.pinwheel()
        case .nut: Self.nut()
        case .chair: Self.chair()
        case .laptop: Self.laptop()
        case .finish: Self.finish()
        case .podium: Self.podium()
        case .cartwheel: Self.cartwheel()
        case .headspin: Self.headspin()
        case .moonwalk: Self.moonwalk()
        case .curtain: Self.curtain()
        case .tiptoe: Self.tiptoe()
        case .hiccup: Self.hiccup()
        case .banana: Self.banana()
        case .pogo: Self.pogo()
        case .unicycle: Self.unicycle()
        case .hotair: Self.hotair()
        case .windy: Self.windy()
        case .poof: Self.poof()
        case .peek: Self.peek()
        case .tiny: Self.tiny()
        case .tower: Self.tower()
        case .feather: Self.feather()
        case .surf: Self.surf()
        case .planes: Self.planes()
        case .pump: Self.pump()
        case .stack: Self.stack()
        case .quake: Self.quake()
        case .hurdles: Self.hurdles()
        case .tightrope: Self.tightrope()
        case .hopscotch: Self.hopscotch()
        case .stairs: Self.stairs()
        case .sleep: Self.sleep()
        case .thaw: Self.thaw()
        case .meeting: Self.meeting()
        }
    }
}

// MARK: - Things that fly

/// The same picture every time: no dice.
func chance(_ i: Int, _ salt: Int) -> Double {
    let x = sin(Double(i) * 127.1 + Double(salt) * 311.7) * 43758.5453
    return x - x.rounded(.down)
}

/// Thrown from one place, or from all over an area, and down again by their weight.
func burst(
    _ kind: Prop.Kind, _ count: Int, at start: Double, from place: CGPoint, now: Double, speed: Double, up: Double = 1, fall: Double = 700,
    lasts: Double = 0.75, size: Double = 1, area: CGSize = .zero, spread: Double = 1, side: Double = 0, isBehind: Bool = false, salt: Int = 0
) -> [Prop] {
    guard now > start, now < start + lasts * 1.2 else { return [] }
    return (0..<count).compactMap { i in
        let life = lasts * (0.75 + 0.45 * chance(i, salt + 1)), t = now - start
        guard t < life else { return nil }
        let angle = (Double(i) + 0.5) / Double(count) * 2 - 1 + (chance(i, salt + 2) - 0.5) * 0.35
        let v = speed * (0.6 + 0.6 * chance(i, salt + 3))
        let x = Double(place.x) + angle * area.width + (angle * spread + side) * v * t * (1 - 0.25 * t / life)
        let y = Double(place.y) + (chance(i, salt + 6) - 0.5) * 2 * area.height - (up * v * (1 - 0.45 * abs(angle)) * t - fall / 2 * t * t)
        let large = size * (0.6 + 0.7 * chance(i, salt + 4))
        // It lies on the ground then, not in it.
        return Prop(
            kind: kind, at: CGPoint(x: x, y: min(y, BoarPose.ground - 5 * large)), size: large * ramp(t, -0.05, 0.08),
            turn: (chance(i, salt + 5) - 0.5) * 720 * t, opacity: 1 - ramp(t, life * 0.55, life), isBehind: isBehind)
    }
}

/// Dust from under the feet: it swells, drifts and is gone.
func puffs(_ count: Int, at start: Double, over: Double, now: Double, side: Double = 1, size: Double = 1, place: (Double) -> CGPoint) -> [Prop] {
    (0..<count).compactMap { i in
        let born = start + over * Double(i) / Double(max(1, count - 1)), life = 0.45 + 0.2 * chance(i, 11), t = now - born
        guard t > 0, t < life else { return nil }
        let u = t / life, from = place(born)
        return Prop(
            kind: .dust, at: CGPoint(x: from.x + side * (26 * u + 12 * chance(i, 12)), y: from.y - 4 - (10 + 14 * chance(i, 13)) * u),
            size: size * (0.45 + 0.85 * ramp(u, -0.2, 0.8)), opacity: 0.75 * (1 - ramp(u, 0.35, 1)), isBehind: i % 2 == 0)
    }
}
