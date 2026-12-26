import Core
import Medal
import SwiftUI

/// The still picture of a medal, drawn from the same model by tools/design/gen_medals.sh.
struct MedalPicture: View {
    let award: Award
    var side = Size.medal
    /// Before it is earned it has no shine.
    var earned = true

    var body: some View {
        Image("Medals/\(award.picture)").resizable().scaledToFit()
            .saturation(earned ? 1 : 0)
            .opacity(earned ? 1 : 0.6)
            .frame(width: side, height: side)
            .accessibilityHidden(true)
    }
}

/// A medal of metal that turns with the finger. Everything on it is also said in words below it.
struct TurningMedal: View {
    let award: Award
    /// On the back. nil for a medal still to come.
    var engraving: String?
    var side = Size.medalStage
    /// Turns before it rests, and whether they may begin.
    var turns = 1
    var isOn = true
    /// It is drawn, or will never be. Building it takes a moment in which nothing else moves.
    var onReady: () -> Void = {}
    @State private var model: MedalModel?
    @State private var drawn = false
    @State private var hand = Hand()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let model {
                MedalStage(model: model, turns: reduceMotion ? 0 : turns, isOn: isOn, hand: hand) {
                    drawn = true
                    onReady()
                }
            }
            if !drawn {
                // It stands just as the model will, so nothing jumps.
                MedalPicture(award: award, side: side, earned: engraving != nil)
            }
        }
        .frame(width: side, height: side)
        .contentShape(.rect)
        .gesture(Sideways(hand: hand))
        .accessibilityHidden(true)
        .task {
            let design = MedalDesign(award, earned: engraving != nil), lines = engraving.map { [$0] } ?? []
            let parts = await Task.detached(priority: .userInitiated) { design.parts(back: lines) }.value
            // Without a model the still picture simply stays.
            model = try? MedalModel(parts)
            if model == nil { onReady() }
        }
    }
}

/// Leads from the finger to the medal.
@MainActor private final class Hand { weak var medal: MedalLayerView? }

/// Sideways it is ours. Up and down the page scrolls, or the sheet goes: a recognizer
/// on the medal's own view would keep those from them even when it refuses to begin.
private struct Sideways: UIGestureRecognizerRepresentable {
    let hand: Hand

    final class Judge: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
            guard let v = (gesture as? UIPanGestureRecognizer)?.velocity(in: gesture.view) else { return false }
            return abs(v.x) > abs(v.y)
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Judge { Judge() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) { hand.medal?.pan(pan) }
}

private struct MedalStage: UIViewRepresentable {
    let model: MedalModel
    let turns: Int
    let isOn: Bool
    let hand: Hand
    let onFirst: () -> Void

    func makeUIView(context: Context) -> MedalLayerView {
        let medal = MedalLayerView(model, turns: turns, onFirst: onFirst)
        hand.medal = medal
        if isOn { medal.begin() }
        return medal
    }

    func updateUIView(_ view: MedalLayerView, context: Context) { if isOn { view.begin() } }
    static func dismantleUIView(_ view: MedalLayerView, coordinator: ()) { view.stop() }
}

/// Draws only while something moves.
final class MedalLayerView: UIView {
    override class var layerClass: AnyClass { CAMetalLayer.self }

    private let stage: Stage?
    private let spins: Bool
    /// The first picture is on its way to the screen.
    private var onFirst: (() -> Void)?
    private var clock: CADisplayLink?
    private var last: CFTimeInterval = 0
    /// Radians, and radians a second. `rest` is the face the medal is on its way to.
    private var yaw = Stage.yaw, pitch = Stage.pitch, speed: Float = 0, lean: Float = 0
    private var rest = Stage.yaw
    private var held = false
    /// Still to come.
    private var turns: Int

    init(_ model: MedalModel, turns: Int, onFirst: @escaping () -> Void) {
        stage = try? Stage()
        spins = turns > 0
        self.turns = turns
        self.onFirst = onFirst
        super.init(frame: .zero)
        isOpaque = false
        let layer = layer as! CAMetalLayer
        layer.device = stage?.device
        layer.pixelFormat = .bgra8Unorm_srgb
        layer.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
        layer.isOpaque = false
        stage?.show(model)
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        let scale = window?.screen.scale ?? traitCollection.displayScale
        (layer as! CAMetalLayer).drawableSize = CGSize(width: bounds.width * scale, height: bounds.height * scale)
        start()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        window == nil ? stop() : start()
    }

    /// Once around or more, so the back and its date are seen without asking.
    func begin() {
        guard turns > 0 else { return }
        rest += 2 * .pi * Float(turns)
        turns = 0
        start()
    }

    func stop() {
        clock?.invalidate()
        clock = nil
    }

    private func start() {
        guard clock == nil, window != nil, stage != nil else { return }
        last = 0
        clock = CADisplayLink(target: self, selector: #selector(tick))
        clock?.add(to: .main, forMode: .common)
    }

    func pan(_ pan: UIPanGestureRecognizer) {
        // A finger across the whole medal gives it half a turn.
        let radians = Float.pi / Float(max(bounds.width, 1))
        switch pan.state {
        case .changed:
            held = true
            let d = pan.translation(in: self)
            pan.setTranslation(.zero, in: self)
            yaw += Float(d.x) * radians
            pitch = min(max(pitch + Float(d.y) * radians * 0.6, -0.6), 0.6)
        case .ended, .cancelled, .failed:
            held = false
            speed = spins ? min(max(Float(pan.velocity(in: self).x) * radians, -25), 25) : 0
            lean = 0
            // The face it would coast to, front or back.
            rest = ((yaw + speed * 0.35 - Stage.yaw) / .pi).rounded() * .pi + Stage.yaw
        default: break
        }
        start()
    }

    @objc private func tick(_ clock: CADisplayLink) {
        let step = last == 0 ? 0 : Float(min(clock.targetTimestamp - last, 1 / 30))
        last = clock.targetTimestamp
        if !held {
            // Two springs that come to rest without swinging back and forth.
            speed += ((rest - yaw) * 14 - speed * 6.4) * step
            yaw += speed * step
            lean += ((Stage.pitch - pitch) * 60 - lean * 14) * step
            pitch += lean * step
        }
        stage?.turn(yaw: yaw, pitch: pitch)
        guard let drawable = (layer as! CAMetalLayer).nextDrawable() else { return }
        nonisolated(unsafe) let shown = drawable
        try? stage?.draw(into: drawable.texture, whenScheduled: { [weak self] in
            shown.present()
            Task { @MainActor in
                self?.onFirst?()
                self?.onFirst = nil
            }
        })
        if !held, abs(rest - yaw) < 0.002, abs(speed) < 0.01, abs(Stage.pitch - pitch) < 0.002, abs(lean) < 0.01 { stop() }
    }
}
