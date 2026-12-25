import Core
import SwiftUI
import WidgetKit

/// The widget, in each of its shapes. The app has it in its catalog only.
/// On the Home Screen it is a picture from edge to edge, always dark enough at the top left for white words.
struct GlanceView: View {
    enum Place: CaseIterable { case square, wide, tall, lockScreen, round, line }

    let look: Glance.Look
    let place: Place
    @Environment(\.widgetRenderingMode) private var mode

    var body: some View {
        // A widget cannot grow with its text, so that stops where the words would be cut.
        shape.dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    @ViewBuilder private var shape: some View {
        switch place {
        case .square: square
        case .wide: wide
        case .tall: tall
        case .lockScreen: lockScreen
        case .round: round
        case .line: line
        }
    }

    // MARK: Home Screen

    private var art: GlanceArt { GlanceArt(look) }

    private var square: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            words
            Spacer(minLength: 0)
            pills
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(Space.md)
        .background { art.picture(wide: false) }
        .foregroundStyle(.white)
    }

    private var wide: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            words
            Spacer(minLength: 0)
            HStack(spacing: Space.xs) { pills }
        }
        .leftHalf()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(Space.md)
        .background { art.picture(wide: true) }
        .foregroundStyle(.white)
    }

    private var tall: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                words
                Spacer(minLength: 0)
                HStack(spacing: Space.xs) { pills }
            }
            .leftHalf()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding([.horizontal, .top], Space.md)
            .background {
                art.picture(wide: true)
                    .mask { LinearGradient(stops: [.init(color: .black, location: 0.86), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom) }
            }
            work.fixedSize(horizontal: false, vertical: true).padding([.horizontal, .bottom], Space.md).padding(.top, Space.xs)
        }
        .foregroundStyle(.white)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let above { above.type(.bodySmStrong, control: true) }
            if let time {
                time.type(place == .square ? .title : .display, control: true).monospacedDigit().lineLimit(1).widgetAccentable()
            } else {
                title.type(place == .square || isLong ? .titleSm : .number, control: true).widgetAccentable()
            }
            if let below { below.type(.bodySmStrong, control: true) }
        }
        .lineLimit(isLong ? 4 : 3)
        .minimumScaleFactor(0.6)
        // On a tinted Home Screen a shadow would be a light.
        .shadow(color: .black.opacity(mode == .fullColor ? 0.45 : 0), radius: 5, y: 1)
        .accessibilityElement(children: .combine)
    }

    /// What was done today, and the days in a row.
    @ViewBuilder private var pills: some View {
        if look.slots > 0 {
            Label { Text("\(look.completed) of \(look.slots)") } icon: { Image(systemName: "checkmark").accessibilityHidden(true) }.pill(mode)
        }
        if let streak = look.streak, streak > 0 {
            Label { Text(verbatim: "\(streak)") } icon: { Image(systemName: "flame.fill").foregroundStyle(BoarColor.glow).accessibilityLabel(Text("Day streak")) }
                .pill(mode)
                .accessibilityElement(children: .combine)
        }
    }

    // MARK: Repetitions

    private var work: some View {
        VStack(spacing: Space.sm) {
            HStack(alignment: .bottom, spacing: Space.md) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(look.work.inSteps ? "Steps today" : "Reps today").type(.bodySmStrong, control: true).opacity(0.9)
                    Text(look.work.today, format: .number).type(.display, control: true).monospacedDigit().widgetAccentable()
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
                VStack(alignment: .leading, spacing: 0) {
                    // Not by the number: ten and ten are two lines.
                    ForEach(parts.indices, id: \.self) { i in
                        let part = parts[i]
                        HStack(spacing: Space.xxs) {
                            Text(part.count, format: .number).type(.bodySmStrong, control: true).monospacedDigit()
                            Text(part.name).type(.label, control: true).opacity(0.85)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            bars
        }
    }

    /// What the number is made of, when it is made of several things.
    private var parts: [(count: Int, name: LocalizedStringKey)] {
        let w = look.work
        guard !w.inSteps else { return [] }
        let all: [(count: Int, name: LocalizedStringKey)] = [(w.squats, "Squats"), (w.pushups, "Push-ups"), (w.steps, "Steps")].filter { $0.0 > 0 }
        return all.count > 1 ? all : []
    }

    private var bars: some View {
        let most = max(look.week.max() ?? 0, 1), calendar = Calendar.current
        return HStack(alignment: .bottom, spacing: Space.xs) {
            ForEach(look.week.indices, id: \.self) { i in
                let count = look.week[i], isToday = i == look.week.count - 1
                let day = calendar.date(byAdding: .day, value: i - look.week.count + 1, to: look.date) ?? look.date
                VStack(spacing: Space.xxs) {
                    Text(count, format: .number.notation(.compactName)).type(.label, control: true).opacity(count == 0 ? 0 : isToday ? 1 : 0.85)
                    Bar(share: Double(count) / Double(most), isToday: isToday)
                    Text(day, format: .dateTime.weekday(.narrow)).type(.label, control: true).opacity(isToday ? 1 : 0.75)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
                .accessibilityElement()
                .accessibilityLabel(Text(day, format: .dateTime.weekday(.wide)))
                .accessibilityValue(Text(count, format: .number))
            }
        }
    }

    // MARK: Lock Screen

    private var lockScreen: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let above { above.font(.headline).widgetAccentable() }
            if let time { time.font(.title2.bold()) } else { title.font(.headline) }
            if let below { below.font(.caption) }
        }
        .lineLimit(2)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var round: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Image(systemName: symbol).font(.caption)
                if let time { time.font(.headline).minimumScaleFactor(0.6).lineLimit(1) }
            }
            .padding(Space.xxs)
        }
        .accessibilityElement()
        .accessibilityLabel(spoken)
    }

    private var line: some View { Label { spoken } icon: { Image(systemName: symbol) } }

    /// In one line.
    private var spoken: Text { time.map { Text("Next: \($0)") } ?? title }

    private var symbol: String {
        switch look.what {
        case .next, .now, .unknown: "figure.walk"
        case .quiet: "moon"
        case .over(let counts, _): counts ? "checkmark" : "moon"
        case .dayOff, .timeOff: "moon"
        case .silent: "bell.slash"
        }
    }

    // MARK: Words

    private var above: Text? {
        switch look.what {
        case .next: Text("Next break")
        case .now: Text("Break time")
        case .silent: Text("No alarm is set")
        default: nil
        }
    }

    /// Large, when it is all there is to say.
    private var time: Text? {
        if case .next(let date) = look.what { Text(date, format: .dateTime.hour().minute()) } else { nil }
    }

    private var title: Text {
        switch look.what {
        case .next, .now: Text("Up you get")
        case .quiet(let end): Text("Quiet until \(end.formatted(date: .omitted, time: .shortened))")
        case .over(let counts, _): counts ? Text("Today is done") : Text("That's it for today")
        case .dayOff: Text("Rest day")
        case .timeOff: Text("Time off")
        case .silent: Text("Open the app to set the alarms.")
        case .unknown: Text("Open the app, and your next break shows here.")
        }
    }

    /// A whole sentence.
    private var isLong: Bool { look.what == .silent || look.what == .unknown }

    private var below: Text? {
        switch look.what {
        case .over(_, let next?), .dayOff(let next?):
            Text("Next: \(next.formatted(.dateTime.weekday(.abbreviated).hour().minute()))")
        case .timeOff: Text("Nothing rings until you are back.")
        default: nil
        }
    }
}

private struct Bar: View {
    /// Of the best day.
    let share: Double
    let isToday: Bool
    private static let height = 56.0

    var body: some View {
        RoundedRectangle(cornerRadius: Radius.sm)
            .fill(isToday ? AnyShapeStyle(LinearGradient(colors: [BoarColor.glow, BoarColor.ember, BoarColor.flame], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(.white.opacity(0.3)))
            .frame(height: max(6, Self.height * share))
            .widgetAccentable(isToday)
            .frame(height: Self.height, alignment: .bottom)
    }
}

private struct Tight: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Space.xxs) {
            configuration.icon
            configuration.title
        }
    }
}

extension View {
    /// The right half is his.
    fileprivate func leftHalf() -> some View {
        containerRelativeFrame(.horizontal, alignment: .leading) { width, _ in width * 0.48 }
    }

    /// On a picture, so it brings its own ground.
    fileprivate func pill(_ mode: WidgetRenderingMode) -> some View {
        labelStyle(Tight()).type(.label, control: true).lineLimit(1).minimumScaleFactor(0.7)
            .padding(.horizontal, Space.xs).padding(.vertical, Space.xxs)
            .background(.black.opacity(mode == .fullColor ? 0.6 : 0.15), in: .capsule)
    }
}

extension Glance.Look {
    /// For the gallery, and while the widget loads.
    static var example: Glance.Look {
        let now = Date.now, next = Calendar.current.date(bySettingHour: 14, minute: 20, second: 0, of: now) ?? now
        var look = Glance.Look(date: now, what: .next(next))
        (look.completed, look.slots, look.streak) = (3, 8, 5)
        (look.work.squats, look.work.pushups) = (28, 18)
        look.week = [52, 38, 64, 0, 45, 58, 46]
        return look
    }
}
