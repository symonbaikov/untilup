import Core
import SwiftUI
import WidgetKit

/// When the next break rings. Everything it shows, the app wrote down for it: see `Glance`.
struct NextBreakWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NextBreak", provider: GlanceProvider()) { entry in
            NextBreakView(look: entry.look)
        }
        .configurationDisplayName("Next break")
        .description("When your next break rings, and how far you are today.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryCircular, .accessoryInline])
        // The picture goes to the edge.
        .contentMarginsDisabled()
    }
}

private struct NextBreakView: View {
    let look: Glance.Look
    @Environment(\.widgetFamily) private var family

    var body: some View {
        GlanceView(look: look, place: place).containerBackground(GlanceArt(look).ground, for: .widget)
    }

    private var place: GlanceView.Place {
        switch family {
        case .systemMedium: .wide
        case .systemLarge: .tall
        case .accessoryRectangular: .lockScreen
        case .accessoryCircular: .round
        case .accessoryInline: .line
        default: .square
        }
    }
}

private struct GlanceEntry: TimelineEntry {
    let look: Glance.Look
    var date: Date { look.date }
}

private struct GlanceProvider: TimelineProvider {
    /// Each is a drawing the system keeps. When they are used up, it asks again.
    private static let most = 48

    func placeholder(in context: Context) -> GlanceEntry { GlanceEntry(look: .example) }

    func getSnapshot(in context: Context, completion: @escaping (GlanceEntry) -> Void) {
        let look = Self.read()?.look(at: .now)
        // In the gallery it shows what it could be.
        completion(GlanceEntry(look: look ?? (context.isPreview ? .example : Glance.unknown(at: .now))))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GlanceEntry>) -> Void) {
        let looks = Self.read()?.looks(from: .now, limit: Self.most) ?? [Glance.unknown(at: .now)]
        // The last one can stay for good: then only the app has news.
        completion(Timeline(entries: looks.map(GlanceEntry.init), policy: looks.count < Self.most ? .never : .atEnd))
    }

    private static func read() -> Glance? { Glance.read()?.moved(to: .current) }
}
