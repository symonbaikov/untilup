import Core
import SwiftUI
import WidgetKit

/// Which of the pictures goes with a moment. They are drawn by tools/widget-art, each in two shapes: "surf-small", "surf-wide".
struct GlanceArt: Equatable {
    /// Without the ending.
    let name: String

    /// While the next break is some time off. With each break comes the next one of the row.
    private static func waiting(_ part: Glance.Part) -> [String] {
        switch part {
        case .morning: ["peek", "sail", "meadow"]
        case .day: ["surf", "pushup", "meadow", "dive", "lift", "sail", "sled"]
        case .evening: ["swing", "camp"]
        case .night: ["moon", "camp"]
        }
    }

    /// Nobody in it: he is hidden, or this is not the time for him.
    private static func empty(_ part: Glance.Part) -> String {
        switch part {
        case .morning: "peek-empty"
        case .day: "sail-empty"
        case .evening: "swing-empty"
        case .night: "moon-empty"
        }
    }

    init(_ look: Glance.Look) {
        let row = Self.waiting(look.part)
        name =
            switch look.what {
            // On the alarm he is never there.
            case .now: "ring"
            // Nobody to wait with, and a sky dark enough for a whole sentence.
            case .silent, .unknown: "swing-empty"
            case _ where look.hidesBoar: Self.empty(look.part)
            case .next: look.isSoon ? "ready" : row[look.turn % row.count]
            case .over(counts: true, _): "party"
            case .over: "sleep"
            case .quiet, .dayOff, .timeOff: "beach"
            }
    }

    /// The colour the picture ends in at its foot.
    var ground: Color { Color("\(name)-ground") }

    /// Fills the space. Where it does not fit, it is cut at the left and the top: he is at the right.
    /// The system greys it on a tinted or clear Home Screen; drawings and colours it would fill with white.
    func picture(wide: Bool) -> some View {
        Color.clear.overlay(alignment: .bottomTrailing) {
            Image("\(name)-\(wide ? "wide" : "small")").resizable().widgetAccentedRenderingMode(.desaturated).scaledToFill()
        }
        .clipped()
        .accessibilityHidden(true)
    }
}
