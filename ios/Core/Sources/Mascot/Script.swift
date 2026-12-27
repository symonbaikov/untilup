import CoreGraphics
import Foundation

/// A thing that plays along. In the units and the place of the boar's own drawing.
public struct Prop: Equatable, Sendable {
    public enum Kind: Sendable {
        case dust, spark, ember, wisp, flake, bolt, kettlebell, dirt, tuft, stone, post, bar, bubble, drop, shard
        case ball, balloon, butterfly, apple, core, bush, puddle, fog, board, note, paper, heap, star, log, leaf, pile, pad, scrap, lock, water
        case kite, plank, cannon, ringBack, ringFront, pin, drum, gift, giftOpen, snowball, sled, bigLeaf, rain, rainbow, cloud, dandelion, seed, mushroom, flower, bee
        case snail, frog, bird, kernel, popcorn, marshmallow, candle, firework, mound, turnip, pinwheel, wheel, nut, nutHalf, clock
        case chair, laptop, laptopShut, ribbon, podium, hurdle, curtain, light, banana, pogo, unicycle, canopy, block, feather, wave, plane, pump, hose, tile, step, wire
        /// `turn` is how far it is pressed down, from -1 to 1.
        case trampoline
        /// `turn` is how much of it is there already.
        case stalk
        /// `turn` is where it is: 1 below his feet, -1 over his head.
        case rope
        /// The fire of something that falls from the sky. `turn` is the way it goes.
        case comet, shock
        /// `turn` is how hot it still is, from 0 to 1.
        case crater
        /// `turn` is how cracked it is, from 0 to 1.
        case ice, rock
        /// A piece of the rock.
        case chunk
        /// The top of a mountain, with snow. `at` is its middle, `turn` the height where it is lost in the dark.
        case peak
        /// Snow in the air, small, or a cloud, large.
        case mist
        /// Mountains far away.
        case range
        /// Wood for a large fire, and the fire. `turn` is how it flickers.
        case beacon, blaze
        /// A road at night and the hills behind it. `turn` is how far it has gone by.
        case road, hills
        /// By the road: a stone, and the one that counts. Both stand on `at`.
        case milestone, goal
        /// Hot lines on the road, 100 units to the left of `at`, times `width`.
        case skid
        case streak, moon
        /// Half a bar, the left one, with its broken end at the right. With `width` -1 the right one. The gold one is the record.
        case beam, goldBeam
        /// What they lie on, higher than the sky. `at` is the middle of its foot.
        case rails
        /// Everything drawn before it is gone 60 units further down.
        case fade
        /// Houses at night. `turn` is how many of their windows are lit: 1 the left ones, 2 the right ones, too, 3 all.
        case town
        /// What he stands on.
        case roof
        /// A firework that opens. The whole part of `turn` is its colour, the rest how far it is, from 0 to 1.
        case bloom
        /// Who sits on his back. They stand on `at` and look to the right. See `bend` and `flap`.
        case car, elephant, longneck, whale
        /// The Earth. `at` is its middle, `bend` how often it has turned, `flap` how much of the sun is behind it.
        case earth
        /// A dark cloud. And light over the whole sky, once.
        case storm, flash
        /// Lightning in a straight piece, from `at` on, `bend` long and `flap` thick.
        case ray
        /// His shadow, standing on `at`. `bend` is how much it runs, `flap` its steps.
        case shade
        /// A calendar on two feet, standing on `at`. `bend` is how much of the busy hour is left, `flap` the tick after it.
        case calendar
    }

    public var kind: Kind
    public var at: CGPoint
    public var size = 1.0
    /// Degrees.
    public var turn = 0.0
    /// 1 is the full width, 0 seen from the side.
    public var width = 1.0
    public var opacity = 1.0
    public var isBehind = false
    /// What a large one moves by itself. The car: its lights, 0 to 1. The elephant: the trunk, 0 down and 1 up. The
    /// dinosaur: the neck, -1 back and 1 forward. The whale: the tail, 0 to 1.
    public var bend = 0.0
    /// The ears of the elephant, 0 to 1; how high the whale blows; the wheels of the car, in turns; 1: the dinosaur is startled.
    public var flap = 0.0
}

/// What happens in a story, as numbers over time. All of it adds to standing still, so parts can be put together freely.
struct Script: Sendable {
    typealias Part = BoarPose.Part

    /// Then he stands, breathes and blinks.
    let length: Double
    /// The moment for whoever wants no movement.
    let still: Double
    /// Goes round and round instead of ending.
    var isLoop = false
    var props: @Sendable (_ time: Double, _ pose: BoarPose, _ reach: Double) -> [Prop] = { _, _, _ in [] }

    private var tracks: [(Part, Track)] = []
    /// Those of them that carry him about.
    private var ways: [(Part, Track)] = []
    fileprivate var waves: [Wave] = []
    fileprivate var gaits: [Gait] = []

    fileprivate struct Wave: Sendable {
        let part: Part
        let size: Double
        let beat: Double
        let from: Double
        let to: Double
        let phase: Double
    }

    fileprivate struct Gait: Sendable {
        let from: Double
        let to: Double
        let beat: Double
        let isGallop: Bool
        let strength: Double
    }

    init(length: Double, still: Double) {
        self.length = length
        self.still = still
    }

    // MARK: writing

    mutating func move(_ part: Part, _ keys: [(Double, Double)], flying: Bool = false) {
        let track = Track(keys, flying: flying)
        tracks.append((part, track))
        if [.x, .edge, .y, .sway, .crouch].contains(part) { ways.append((part, track)) }
    }

    /// A shiver or a wobble. It grows and dies down softly.
    mutating func shake(_ part: Part, by size: Double, beat: Double, _ from: Double, _ to: Double, phase: Double = 0) {
        waves.append(Wave(part: part, size: size, beat: beat, from: from, to: to, phase: phase))
    }

    mutating func gallop(_ from: Double, _ to: Double, beat: Double = 3.6, strength: Double = 1) {
        gaits.append(Gait(from: from, to: to, beat: beat, isGallop: true, strength: strength))
    }

    mutating func trot(_ from: Double, _ to: Double, beat: Double = 2.6, strength: Double = 1) {
        gaits.append(Gait(from: from, to: to, beat: beat, isGallop: false, strength: strength))
    }

    /// Down, up, and down again: what makes a jump a jump is before and after it.
    mutating func jump(at start: Double, height: Double, air: Double, windup: Double = 0.2, tuck: Double = 1) {
        let end = start + air, k = min(1.3, 0.55 + height / 110)
        // Thrown up, so half of it is the way up.
        move(.y, (0...12).map { i in
            let u = Double(i) / 12
            return (start + u * air, 4 * height * u * (1 - u))
        }, flying: true)
        move(.crouch, [(start - windup, 0), (start - 0.05, 15 * k), (start + 0.05, 0)])
        move(.squash, [
            (start - windup, 0), (start - 0.05, 0.09 * k), (start + 0.06, -0.12 * k), (start + air * 0.5, -0.01), (end - 0.04, -0.07 * k),
            (end + 0.07, 0.17 * k), (end + 0.2, -0.045 * k), (end + 0.34, 0.015 * k), (end + 0.46, 0),
        ])
        move(.crouch, [(end - 0.02, 0), (end + 0.09, 13 * k), (end + 0.26, -2), (end + 0.42, 0)])
        move(.nod, [(start - windup, 0), (start - 0.05, 6), (start + air * 0.35, -9 * k), (end, 3), (end + 0.1, 9 * k), (end + 0.3, -2), (end + 0.45, 0)])
        move(.lean, [(start - 0.05, 0), (start + air * 0.25, -8 * tuck), (end - 0.05, 5 * tuck), (end + 0.2, 0)])
        for (i, x, y) in [(0, -13.0, 8.0), (1, 13, 13), (2, -15, 9), (3, 15, 14)] {
            move(.footX(i), [(start, 0), (start + air * 0.45, x * tuck), (end - 0.02, x * 0.25 * tuck), (end + 0.12, 0)])
            move(.footY(i), [(start, 0), (start + air * 0.45, y * tuck), (end - 0.03, 0)])
        }
    }

    /// One squat, down and up.
    mutating func squat(at start: Double, down: Double = 0.3, up: Double = 0.28, depth: Double = 1) {
        let low = start + down, end = low + up
        move(.crouch, [(start, 0), (low, 20 * depth), (end, -3), (end + 0.16, 0)])
        move(.squash, [(start, 0), (low, 0.1 * depth), (end - 0.03, -0.05), (end + 0.16, 0)])
        move(.nod, [(start, 0), (start + down * 0.6, -5), (low + 0.05, 5), (end, -4), (end + 0.18, 0)])
        move(.headY, [(start, 0), (low + 0.04, 5), (end, -3), (end + 0.18, 0)])
        for (i, x) in [(0, -7.0), (1, 7), (2, -8), (3, 8)] { move(.footX(i), [(start, 0), (start + 0.16, x), (end, x), (end + 0.16, 0)]) }
    }

    /// Shakes himself like a wet dog, from the head to the tail.
    mutating func shiver(_ from: Double, _ to: Double) {
        shake(.nod, by: 15, beat: 6.5, from, to - 0.12)
        shake(.headX, by: 6, beat: 6.5, from, to - 0.12, phase: 0.2)
        shake(.sway, by: 6, beat: 6.5, from + 0.06, to - 0.04, phase: 0.4)
        shake(.lean, by: 3, beat: 6.5, from + 0.06, to - 0.04, phase: 0.6)
        shake(.tail, by: 22, beat: 6.5, from + 0.1, to, phase: 0.8)
        shake(.earLeft, by: 22, beat: 6.5, from, to, phase: 0.3)
        shake(.earRight, by: 22, beat: 6.5, from, to, phase: 0.8)
        shake(.wind, by: 16, beat: 6.5, from, to, phase: 0.55)
        move(.eyes, [(from, 0), (from + 0.08, -1), (to - 0.06, -1), (to + 0.06, 0)])
    }

    /// Eyes shut with joy.
    mutating func beam(_ from: Double, _ to: Double) {
        move(.eyes, [(from, 0), (from + 0.1, -1), (to - 0.1, -1), (to, 0)])
        move(.mouth, [(from, 0), (from + 0.14, 0.75), (to - 0.1, 0.6), (to + 0.1, 0)])
        move(.blush, [(from, 0), (from + 0.2, 0.25), (to, 0.2), (to + 0.4, 0)])
    }

    // MARK: reading

    /// Everything but what follows by its own weight.
    private func plain(at time: Double) -> BoarPose {
        var pose = BoarPose.rest
        for (part, track) in tracks { pose[part] += track.value(at: time) }
        for w in waves where time > w.from && time < w.to {
            let edge = min(0.16, (w.to - w.from) / 2)
            let strength = ramp(time, w.from, w.from + edge) * (1 - ramp(time, w.to - edge, w.to))
            pose[w.part] += w.size * strength * sin(2 * .pi * (w.beat * (time - w.from) + w.phase))
        }
        for g in gaits where time > g.from - 0.05 && time < g.to { g.add(to: &pose, at: time) }
        return pose
    }

    /// Up and to the right, in units a second.
    private func speed(at time: Double, reach: Double) -> CGVector {
        let step = 1.0 / 120
        func place(_ t: Double) -> (Double, Double) {
            var x = 0.0, y = 0.0
            for (part, track) in ways {
                switch part {
                case .x, .sway: x += track.value(at: t)
                case .edge: x += track.value(at: t) * reach
                case .y: y += track.value(at: t)
                case .crouch: y -= track.value(at: t)
                default: break
                }
            }
            return (x, y)
        }
        let a = place(time - step), b = place(time)
        let dx = (b.0 - a.0) / step, dy = (b.1 - a.1) / step
        // Out of sight he may change sides.
        return CGVector(dx: abs(dx) > 4000 ? 0 : dx, dy: abs(dy) > 9000 ? 0 : dy)
    }

    /// `calm` from 1 to 0: how much still lives in him once the story is over.
    func pose(at time: Double, reach: Double, calm: Double = 1) -> BoarPose {
        var pose = plain(at: time)

        // Ears, tail and mane are light: they come after, and swing when he stops.
        var drag = 0.0, lift = 0.0, ear = 0.0, ear2 = 0.0, tail = 0.0, nod = 0.0
        let step = 1.0 / 60
        for i in 0..<30 {
            let ago = (Double(i) + 0.5) * step, v = speed(at: time - ago, reach: reach)
            func swing(_ beat: Double, _ dies: Double) -> Double {
                let w = 2 * .pi * beat
                return exp(-dies * ago) * (cos(w * ago) - dies / w * sin(w * ago)) * step
            }
            let slow = 11 * exp(-11 * ago) * step
            drag += v.dx * slow
            lift += v.dy * slow
            ear += v.dy * swing(3.1, 7.5) + v.dx * 0.35 * swing(3.1, 7.5)
            ear2 += v.dy * swing(3.7, 7) - v.dx * 0.3 * swing(3.7, 7)
            tail += v.dy * swing(2.5, 6) - v.dx * 0.5 * swing(2.5, 6)
            nod += v.dy * swing(3.4, 9)
        }
        pose[.wind] += soft(-drag * 0.075, 30)
        pose[.flame] *= 1 + soft(-lift * 0.0011, 0.3)
        pose[.earLeft] += soft(ear * 0.85, 26)
        pose[.earRight] += soft(ear2 * 0.85, 26)
        pose[.tail] += soft(-tail * 0.9, 34)
        pose[.headY] += soft(-nod * 0.12, 5)

        // His belly is on the ground then, however many movements add up.
        if pose[.crouch] > 9 { pose[.crouch] = 9 + soft(pose[.crouch] - 9, 9) }

        // Standing is not standing still.
        let idle = (isLoop ? 0 : ramp(time, length - 0.4, length + 0.5)) * calm
        if idle > 0 {
            let breath = sin(2 * .pi * time / 3.4)
            pose[.squash] += 0.011 * breath * idle
            pose[.headY] += 1.3 * sin(2 * .pi * time / 3.4 - 0.7) * idle
            pose[.tail] += 7 * sin(2 * .pi * time / 1.7) * idle
            pose[.earRight] += 13 * twitch(time - length, every: 5.3, first: 2.1) * idle
            pose[.earLeft] += 11 * twitch(time - length, every: 7.1, first: 4.4) * idle
            pose[.eyes] *= 1 - max(blink(time - length, every: 3.7, first: 1.3), blink(time - length, every: 8.9, first: 1.62)) * idle
        }
        pose[.eyes] = min(1, max(0, pose[.eyes]))
        pose[.mouth] = min(1, max(0, pose[.mouth]))
        pose[.fire] = max(0, pose[.fire]) * calm
        return pose
    }

    /// Never more than `most`, and no corner where it is reached.
    private func soft(_ value: Double, _ most: Double) -> Double { most * tanh(value / most) }

    private func blink(_ time: Double, every: Double, first: Double) -> Double {
        guard time > 0 else { return 0 }
        let t = (time - first + every).truncatingRemainder(dividingBy: every)
        return time < first ? 0 : ramp(t, 0, 0.07) * (1 - ramp(t, 0.09, 0.2))
    }

    private func twitch(_ time: Double, every: Double, first: Double) -> Double {
        guard time > first else { return 0 }
        let t = (time - first).truncatingRemainder(dividingBy: every)
        return t > 0.5 ? 0 : sin(2 * .pi * 4 * t) * ramp(t, 0, 0.06) * (1 - ramp(t, 0.15, 0.5))
    }
}

extension BoarPose.Part {
    static func footX(_ i: Int) -> Self { Self(rawValue: foot0X.rawValue + i)! }
    static func footY(_ i: Int) -> Self { Self(rawValue: foot0Y.rawValue + i)! }
}

extension Script.Gait {
    fileprivate func add(to pose: inout BoarPose, at time: Double) {
        let strength = strength * ramp(time, from - 0.05, from + 0.1) * (1 - ramp(time, to - 0.18, to))
        let phases = isGallop ? [0.12, 0.58, 0, 0.46] : [0, 0.5, 0.5, 0]
        let turn = 2 * .pi * beat * (time - from)
        for i in 0..<4 {
            let p = turn + 2 * .pi * phases[i]
            // Forward through the air, back along the ground.
            pose[.footX(i)] += (isGallop ? 25 : 15) * cos(p) * strength
            pose[.footY(i)] += (isGallop ? 17 : 12) * pow(max(0, -sin(p)), 1.4) * strength
        }
        if isGallop {
            pose[.y] += 11 * (0.5 - 0.5 * cos(turn + 0.9)) * strength
            pose[.lean] += 6.5 * sin(turn + 0.4) * strength
            pose[.nod] += -5 * sin(turn + 0.1) * strength
            pose[.squash] += 0.035 * cos(turn + 0.9) * strength
        } else {
            pose[.y] += 5 * (0.5 - 0.5 * cos(2 * turn)) * strength
            pose[.lean] += 1.6 * sin(turn) * strength
            pose[.nod] += 2.5 * sin(2 * turn + 0.8) * strength
            pose[.squash] += 0.018 * cos(2 * turn) * strength
        }
    }
}
