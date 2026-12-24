/// Too dark to see anyone? Goes by how far the camera stays below the brightness it aims
/// for, in EV: 0 when it has light enough, well below once it cannot do any more. A dark
/// shirt or wall does not lower it, because the camera makes up for those.
/// Thresholds are guesses until checked in a dark room on a real phone.
public struct LightMeter: Sendable {
    static let dark = -2.0
    static let lit = -1.5
    static let delay = 0.8

    public private(set) var isDark = false
    private var pending: Double?

    public init() {}

    public mutating func add(_ frame: PoseFrame) {
        guard let light = frame.light, isDark ? light > Self.lit : light < Self.dark else {
            pending = nil
            return
        }
        // Like the other hints: it has to last, so that one frame does not flash a message.
        if frame.time - (pending ?? frame.time) >= Self.delay {
            isDark.toggle()
            pending = nil
        } else if pending == nil {
            pending = frame.time
        }
    }
}
