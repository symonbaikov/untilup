import Mascot
import QuartzCore
import SwiftUI

/// The boar in one of his stories, as wide as there is room. He plays it once, then stands and breathes for a while.
/// A picture without movement when the phone is set so. Nothing for VoiceOver: whatever he is glad about is in words, too.
struct BoarStage: View {
    let story: Story
    var mane = 1.0
    /// Points from his hooves to the top of his mane.
    var side = Size.boar
    /// Room for his leaps, in parts of `side`. What is `over` reaches into the space above and takes none of its own.
    var headroom = 0.35
    var over: CGFloat = 0
    /// The same below him.
    var under: CGFloat = 0
    /// He was seen already, and only stands there.
    var isOld = false
    /// On the clock of the screen, when something else goes with him. nil: as soon as he is there.
    /// Infinity: not yet, but the first picture is there. Drawing it takes longest, so that is over then.
    var startsAt: Double?

    private enum Act { case story, idle, over }
    private struct Cue: Equatable { let story: Story, startsAt: Double? }

    /// On the clock of the screen.
    @State private var start = Double.infinity
    @State private var clock = ScreenClock()
    @State private var act = Act.story
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    var body: some View {
        GeometryReader { room in
            let reach = Boar.reach(width: room.size.width, side: side)
            if let time = Self.pinned {
                boar(story.frame(at: time, reach: reach, mane: mane), time: time)
            } else if reduceMotion {
                boar(story.picture(mane: mane), time: 0)
            } else {
                let time = min(story.end, max(0, clock.now - start))
                boar(story.frame(at: time, reach: reach, mane: mane), time: time)
                #if DEBUG
                    .onChange(of: clock.now) { FrameMeter.note(clock.now, story, at: time, isPlaying: time > 0 && act == .story) }
                #endif
            }
        }
        .frame(height: side * (1 + headroom) + over + under)
        .padding(.top, -over)
        .padding(.bottom, -under)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: Cue(story: story, startsAt: startsAt)) { await play() }
        .onChange(of: pace, initial: true) { clock.run(pace) }
        .onDisappear { clock.run(nil) }
        .onChange(of: phase) {
            // Back in the app he sleeps on.
            if phase == .active, story.isLoop, act == .over { Task { await play() } }
        }
    }

    private func boar(_ frame: (pose: BoarPose, props: [Prop]), time: Double) -> some View {
        Boar(pose: frame.pose, props: frame.props, time: time, side: side, under: under)
    }

    /// Every picture the screen can show while he plays, 60 a second are enough for breathing. nil: nothing moves.
    private var pace: Float? { reduceMotion || Self.pinned != nil || act == .over || phase != .active ? nil : act == .story ? 120 : 60 }

    private func play() async {
        // The screen has to be there first.
        start = startsAt ?? CACurrentMediaTime() + (isOld ? -story.length : Motion.base)
        act = isOld || story.isLoop ? .idle : .story
        guard start.isFinite else { return }
        // After another tab it stands still.
        clock.run(pace)
        if act == .story {
            try? await Task.sleep(for: .seconds(max(0, start + story.length - CACurrentMediaTime())))
            if Task.isCancelled { return }
            act = .idle
        }
        try? await Task.sleep(for: .seconds(max(0, start + story.end - CACurrentMediaTime()) + 0.1))
        if !Task.isCancelled { act = .over }
    }

    /// `-at 1.5`: that moment only, for pictures.
    private static let pinned: Double? = {
        #if DEBUG
        UserDefaults.standard.string(forKey: "at").flatMap(Double.init)
        #else
        nil
        #endif
    }()
}

/// Goes on with every picture of the screen. A `TimelineView` gives 60 a second at most, on an iPhone that shows 120.
@MainActor @Observable
private final class ScreenClock {
    /// When the next picture will be seen.
    private(set) var now = CACurrentMediaTime()
    @ObservationIgnored private var link: CADisplayLink?
    /// Seconds since the last picture, before the next one is drawn.
    @ObservationIgnored var onTick: ((Double) -> Void)?

    /// Pictures a second. nil: stop.
    func run(_ rate: Float?) {
        guard let rate else {
            link?.invalidate()
            link = nil
            return
        }
        if link == nil {
            let link = CADisplayLink(target: self, selector: #selector(tick))
            link.add(to: .main, forMode: .common)
            self.link = link
        }
        link?.preferredFrameRateRange = CAFrameRateRange(minimum: min(rate, 80), maximum: rate, preferred: rate)
    }

    @objc private func tick(_ link: CADisplayLink) {
        onTick?(link.targetTimestamp - now)
        now = link.targetTimestamp
    }
}

/// The boar at the end of a hard set: as low as the person is, at every moment. When he came and when he goes are on the clock of the screen.
struct BoarSupport: View {
    /// 0 at the top, 1 low enough to count.
    let low: Double
    /// How hard it is, up to 1.
    let strain: Double
    let mane: Double
    let start: Double
    var leaves: Double?
    var side = Size.boarSmall

    /// The camera sees thirty pictures a second, the screen shows more: he follows softly.
    @MainActor private final class Follower {
        var low = 0.0, strain = 0.0
        var goal = (low: 0.0, strain: 0.0)
        func step(_ seconds: Double) {
            let seconds = min(0.1, max(0, seconds))
            low += (goal.low - low) * (1 - exp(-seconds * 14))
            strain += (goal.strain - strain) * (1 - exp(-seconds * 6))
        }
    }

    @State private var clock = ScreenClock()
    @State private var follower = Follower()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { room in
            let now = clock.now, reach = Boar.reach(width: room.size.width, side: side)
            let frame = reduceMotion
                ? Support.picture(mane: mane)
                : Support.frame(
                    at: max(0, now - start), low: follower.low, strain: follower.strain, leaving: leaves.map { max(0, now - $0) },
                    reach: reach, mane: mane)
            Boar(pose: frame.pose, props: frame.props, time: now - start, side: side)
        }
        .frame(height: side * 1.04)
        .padding(.top, -Space.lg)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: low, initial: true) { follower.goal.low = min(1, low) }
        .onChange(of: strain, initial: true) { follower.goal.strain = strain }
        .onAppear {
            clock.onTick = { [follower] in follower.step($0) }
            // Next to the camera and Vision, sixty are enough.
            if !reduceMotion { clock.run(60) }
        }
        .onDisappear { clock.run(nil) }
    }
}

#if DEBUG
import os

/// Says in the log how smooth a story was.
@MainActor
private enum FrameMeter {
    static var last: Double?
    /// Only this one: another may be asleep further down.
    static var story: Story?
    static var gaps: [Double] = []
    static var worst = (gap: 0.0, at: 0.0)

    static func note(_ now: Double, _ story: Story, at time: Double, isPlaying: Bool) {
        if isPlaying {
            if Self.story != story { (Self.story, last, gaps, worst) = (story, nil, [], (0, 0)) }
            if let last {
                gaps.append(now - last)
                if now - last > worst.gap { worst = (now - last, time) }
            }
            last = now
        } else if Self.story == story, gaps.count > 30 {
            let sorted = gaps.sorted(), usual = sorted[sorted.count / 2]
            let line = "boar \(story.rawValue): \(gaps.count) frames, \(Int((1 / usual).rounded())) a second, "
                + "late \(gaps.count { $0 > usual * 1.6 }), longest \(Int(worst.gap * 1000)) ms before \(worst.at.formatted(.number.precision(.fractionLength(2)))) s, "
                + "low power \(ProcessInfo.processInfo.isLowPowerModeEnabled), heat \(ProcessInfo.processInfo.thermalState.rawValue)"
            Logger(subsystem: "boar", category: "frames").notice("\(line, privacy: .public)")
            print(line)
            gaps = []
            worst = (0, 0)
            last = nil
        }
    }
}
#endif

extension View {
    /// The boar on the upper edge of a card. nil: the card alone.
    func boar(_ story: Story?, mane: Double, isOld: Bool = false) -> some View {
        VStack(spacing: 0) {
            if let story {
                let side = Size.boarSmall
                // Lying down he needs little room. Out of the ice he leaps, into the space above.
                BoarStage(story: story, mane: mane, side: side, headroom: story.isLoop ? -0.36 : 0.04, over: story.isLoop ? Space.md : Space.lg, isOld: isOld)
                    // His feet are on the edge.
                    .padding(.bottom, -Boar.sole * side / Boar.square)
                    .zIndex(1)
            }
            self
        }
    }
}
