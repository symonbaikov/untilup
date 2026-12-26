import AVFAudio
import Core
import Mascot
import QuartzCore
import Storage
import SwiftUI

/// The moment a medal is earned: the boar, the medal over him, a fanfare and a knock in the hand, all on one clock.
/// It ends by itself, and nobody has to wait for it: the way on is there all the time.
struct MedalScene: View {
    let medal: GivenAward
    /// nil: the boar is hidden, and the medal comes alone.
    let story: Story?
    var mane = 1.0
    /// With the largest letters everything here is smaller, so that the words have room.
    var isSmall = false
    var onLanding: () -> Void = {}

    @State private var start: Double?
    @State private var act = Act.waits
    @State private var shake = 0
    @State private var isReady = false
    /// What he will play with fades in while the medal is on its way.
    @State private var isSet = false
    /// How bright the blow still is.
    @State private var blaze = 0.0
    @State private var sound = MedalSound()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Act { case waits, flies, lands }

    private var side: CGFloat { isSmall ? Size.medalSceneSmall : Size.medalScene }
    private var boar: CGFloat { isSmall ? Size.boarSmall : Size.boar }
    private var lands: Double { story?.medalLands ?? 0.8 }
    /// Out of what he broke. nil: from above.
    private var blow: Story.Blow? { story?.blow }
    private var hidden: CGSize {
        guard let blow else { return CGSize(width: 0, height: -side * 2) }
        return CGSize(width: blow.x * boar, height: side / 2 + Space.xs + (1 - blow.y) * boar)
    }

    var body: some View {
        VStack(spacing: Space.xs) {
            TurningMedal(
                award: medal.award, engraving: medal.at.formatted(date: .numeric, time: .omitted), side: side, turns: 4, isOn: act != .waits || reduceMotion, onReady: { isReady = true })
                .scaleEffect(act == .waits ? 0.08 : act == .flies ? 1.18 : 1)
                .offset(act == .waits ? hidden : CGSize(width: 0, height: act == .flies ? -Space.md : 0))
                .opacity(act == .waits ? 0 : 1)
                .background { Rays(side: side).scaleEffect(act == .lands ? 1 : 0.1).opacity(act == .lands ? 1 : 0) }
            if let story {
                BoarStage(story: story, mane: mane, side: boar, headroom: 0, over: side + Space.xxl * 3, under: Space.xxl, startsAt: start ?? .infinity)
                    .padding(.horizontal, -Space.lg)
                    .opacity(isSet ? 1 : 0)
                    .background(alignment: .bottom) { light }
                    .allowsHitTesting(false)
                    .onAppear { withAnimation(.easeOut(duration: Motion.base)) { isSet = true } }
            }
        }
        .keyframeAnimator(initialValue: CGSize.zero, trigger: shake) { $0.offset($1) } keyframes: { _ in
            KeyframeTrack(\.width) {
                for x in [9.0, -7, 5, -3, 0] { LinearKeyframe(x, duration: 0.05) }
            }
            KeyframeTrack(\.height) {
                for y in [12.0, -8, 6, -3, 0] { LinearKeyframe(y, duration: 0.05) }
            }
        }
        .task { await play() }
        .onDisappear { sound.stop() }
    }

    private var light: some View {
        RadialGradient(colors: [BoarColor.cream, BoarColor.ember.opacity(0.5), BoarColor.flame.opacity(0)], center: .center, startRadius: 0, endRadius: side * 1.5)
            .frame(width: side * 3, height: side * 3)
            .offset(x: (blow?.x ?? 0) * boar, y: side * 1.1 - (blow?.y ?? 0) * boar)
            .opacity(blaze)
    }

    private func play() async {
        // Not behind a locked screen or another app: it is played once.
        while UIApplication.shared.applicationState != .active, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(50)) }
        // The medal has to be there first, or the start is lost. Not at any price.
        let patience = CACurrentMediaTime() + 1.5
        while !isReady, CACurrentMediaTime() < patience, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(15)) }
        guard !Task.isCancelled else { return }
        let start = CACurrentMediaTime() + Motion.base
        sound.play(crash: !reduceMotion && blow != nil ? story.map { ("medal-\($0.rawValue)", start) } : nil, landing: reduceMotion ? start + 0.3 : start + lands)
        self.start = start
        if reduceMotion {
            act = .lands
            onLanding()
            return UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        let fist = UIImpactFeedbackGenerator(style: .heavy)
        fist.prepare()
        if let blow {
            if let first = blow.first {
                guard await reach(start + first) else { return }
                fist.impactOccurred(intensity: 0.6)
            }
            guard await reach(start + blow.time) else { return }
            fist.impactOccurred()
            shake += 1
            // Once, and soft at the edge: nothing here flickers.
            blaze = 0.8
            withAnimation(.easeOut(duration: 0.55)) { blaze = 0 }
        }
        let flight = blow.map { lands - $0.time - 0.06 } ?? 0.45
        guard await reach(start + lands - flight) else { return }
        withAnimation(.timingCurve(0.12, 0.75, 0.35, 1, duration: flight)) { act = .flies }
        guard await reach(start + lands) else { return }
        withAnimation(.spring(duration: 0.45, bounce: 0.45)) { act = .lands }
        withAnimation(.easeOut(duration: Motion.base)) { onLanding() }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// false: it was left before.
    private func reach(_ time: Double) async -> Bool {
        try? await Task.sleep(for: .seconds(max(0, time - CACurrentMediaTime())))
        return !Task.isCancelled
    }
}

/// Light behind the medal, going round slowly for a while.
private struct Rays: View {
    let side: CGFloat
    @State private var turn = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Canvas { context, size in
            let middle = CGPoint(x: size.width / 2, y: size.height / 2), far = size.width / 2
            let light = GraphicsContext.Shading.radialGradient(
                Gradient(colors: [BoarColor.glow.opacity(0.55), BoarColor.ember.opacity(0.22), BoarColor.flame.opacity(0)]), center: middle, startRadius: far * 0.3, endRadius: far)
            for i in 0..<14 {
                let a = Double(i) / 14 * 2 * .pi, wide = i % 2 == 0 ? 0.13 : 0.06, long = far
                var p = Path()
                p.move(to: middle)
                p.addLine(to: CGPoint(x: middle.x + long * cos(a - wide), y: middle.y + long * sin(a - wide)))
                p.addLine(to: CGPoint(x: middle.x + long * cos(a + wide), y: middle.y + long * sin(a + wide)))
                context.fill(p, with: light)
            }
        }
        .frame(width: side * 2.1, height: side * 2.1)
        .rotationEffect(.degrees(turn))
        .onAppear { if !reduceMotion { withAnimation(.easeOut(duration: 24)) { turn = 160 } } }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A crash and a fanfare. Not in silent mode, and music that is on goes on.
@MainActor
final class MedalSound {
    /// Kept by this phone, not in the history.
    nonisolated static let key = "medalSound"
    static var isOn: Bool { UserDefaults.standard.object(forKey: key) as? Bool ?? true }

    /// In the file the medal comes to rest after so many seconds.
    private static let lead = 0.3
    private var players: [AVAudioPlayer] = []

    /// Both on the clock of the screen.
    func play(crash: (name: String, start: Double)?, landing: Double) {
        guard Self.isOn else { return }
        // Each time: listening to an alarm sound in Settings leaves the louder kind behind.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        if let crash { add(crash.name, at: crash.start) }
        add("medal-fanfare", at: landing - Self.lead)
    }

    private func add(_ name: String, at time: Double) {
        guard let file = Bundle.main.url(forResource: name, withExtension: "caf"), let player = try? AVAudioPlayer(contentsOf: file) else { return }
        player.prepareToPlay()
        player.play(atTime: player.deviceCurrentTime + max(0, time - CACurrentMediaTime()))
        players.append(player)
    }

    func stop() {
        let old = players
        players = []
        old.forEach { $0.setVolume(0, fadeDuration: Motion.base) }
        Task {
            try? await Task.sleep(for: .seconds(Motion.base))
            old.forEach { $0.stop() }
        }
    }
}

/// An oink during a set, by the same rules. Away from the main thread: opening the sound takes a quarter of a second, and the camera counts on.
actor SetSound {
    private var players: [AVAudioPlayer] = []

    func play(_ name: String) {
        guard UserDefaults.standard.object(forKey: MedalSound.key) as? Bool ?? true,
            let file = Bundle.main.url(forResource: name, withExtension: "caf")
        else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        guard let player = try? AVAudioPlayer(contentsOf: file) else { return }
        players.removeAll { !$0.isPlaying }
        players.append(player)
        player.play()
    }

    func stop() {
        players.forEach { $0.setVolume(0, fadeDuration: 0.2) }
    }
}

extension View {
    /// Night, with a few stars: for the medals.
    @ViewBuilder func nightSky(_ isNight: Bool) -> some View {
        if isNight {
            background {
                Canvas { context, size in
                    for i in 0..<46 {
                        func dice(_ salt: Double) -> Double { let x = sin(Double(i) * 78.233 + salt * 37.719) * 43758.5453; return x - x.rounded(.down) }
                        let r = 0.6 + 1.1 * dice(3)
                        context.fill(
                            Path(ellipseIn: CGRect(x: dice(1) * size.width, y: dice(2) * size.height * 0.62, width: 2 * r, height: 2 * r)),
                            with: .color(AppColor.text.opacity(0.12 + 0.4 * dice(4))))
                    }
                }
                .ignoresSafeArea()
                .accessibilityHidden(true)
            }
        } else {
            self
        }
    }
}
