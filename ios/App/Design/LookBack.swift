import Core
import SwiftUI

/// A number on its way up. Only the picture counts: what is spoken is the end of it.
struct CountingNumber: View, Animatable {
    var value: Double
    nonisolated var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    init(_ value: Double) { self.value = value }

    var body: some View { Text(verbatim: Int(value.rounded()).formatted()).monospacedDigit() }
}

/// Runs from 0 to 1 whenever its content comes on screen.
struct Rising<Content: View>: View {
    /// A light tap in the hand at the end.
    var taps = false
    @ViewBuilder let content: (Double) -> Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress = 0.0
    @State private var landings = 0

    var body: some View {
        content(reduceMotion ? 1 : progress)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeOut(duration: Motion.fill)) { progress = 1 } completion: { landings += 1 }
            }
            .onDisappear { progress = 0 }
            .sensoryFeedback(trigger: landings) { _, _ in taps && progress == 1 ? .impact(weight: .light) : nil }
    }
}

/// How many of today's breaks are done.
struct DayRing: View {
    let done: Int
    let total: Int

    var body: some View {
        Rising(taps: done > 0) { progress in
            let share = total > 0 ? min(Double(done) / Double(total), 1) : 0
            ZStack {
                Circle().inset(by: Stroke.ring / 2).stroke(AppColor.border, lineWidth: Stroke.ring)
                if done > 0 {
                    Circle().inset(by: Stroke.ring / 2)
                        .trim(from: 0, to: share * progress)
                        .stroke(AppColor.accent, style: StrokeStyle(lineWidth: Stroke.ring, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                VStack(spacing: 0) {
                    CountingNumber(Double(done) * progress).type(.titleSm, control: true)
                    Text("of \(total)").type(.label, control: true).foregroundStyle(AppColor.textMuted)
                }
                // Larger, it would not fit. The card says it in words then.
                .dynamicTypeSize(...DynamicTypeSize.large)
            }
        }
        .frame(width: Size.ring, height: Size.ring)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(done) of \(total) breaks"))
    }
}

/// A number and what it counts, in one line. Read as one, like a `StatTile`.
struct Fact: View {
    let value: String
    let label: LocalizedStringKey

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
            Text(verbatim: value).type(.bodyStrong)
            Text(label).type(.bodySm).foregroundStyle(AppColor.textMuted)
        }
        .accessibilityElement(children: .combine)
    }
}

/// The same with the words first, over the whole width.
struct FactRow: View {
    let label: LocalizedStringKey
    let value: String
    var detail: LocalizedStringKey?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Divider().overlay(AppColor.border)
            let layout = typeSize > .xxLarge
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.sm))
            layout {
                Text(label).type(.bodySm).foregroundStyle(AppColor.textMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: value).type(.bodyStrong).layoutPriority(1)
            }
            if let detail { Text(detail).type(.bodySm) }
        }
        .accessibilityElement(children: .combine)
    }
}

extension Journal.Level {
    var name: LocalizedStringResource {
        switch self {
        case .none: "Nothing yet"
        case .started: "Started"
        case .counted: "Counts"
        case .full: "Full day"
        }
    }
}

/// One day's square. The sign in the corner and the outline say it without colour too.
struct DaySquare: View {
    let level: Journal.Level
    /// A freeze was used for it. Whatever was done then, this is what it shows.
    var isFrozen = false
    var number: String?
    var side = Size.icon

    var body: some View {
        RoundedRectangle(cornerRadius: Radius.sm).fill(fill)
            .overlay {
                if level == .started, !isFrozen {
                    RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(AppColor.accentInk, lineWidth: Stroke.strong)
                }
            }
            .overlay {
                if let number {
                    Text(verbatim: number).type(level == .none && !isFrozen ? .bodySm : .bodySmStrong, control: true)
                        .foregroundStyle(ink)
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                }
            }
            .overlay(alignment: number == nil ? .center : .topTrailing) {
                if let sign {
                    Image(systemName: sign).resizable().scaledToFit().fontWeight(.black)
                        .foregroundStyle(ink)
                        .frame(width: Size.sign, height: Size.sign)
                        .padding(Space.xxs)
                }
            }
            .frame(width: side, height: side)
    }

    private var sign: String? {
        if isFrozen { return "snowflake" }
        return switch level {
        case .none, .started: nil
        case .counted: "checkmark"
        case .full: "bolt.fill"
        }
    }

    private var fill: Color {
        if isFrozen { return AppColor.iceSoft }
        return switch level {
        case .none: AppColor.surface
        case .started: AppColor.bg
        case .counted: AppColor.accentSoft
        case .full: AppColor.accent
        }
    }

    private var ink: Color {
        if isFrozen { return AppColor.onIceSoft }
        return switch level {
        case .none: AppColor.textMuted
        case .started, .counted: AppColor.text
        case .full: AppColor.onAccent
        }
    }
}

/// The month fills in with what was done. Sideways, or with the arrows, to the months before.
struct MonthCalendar: View {
    let journal: Journal
    /// Days that used a freeze.
    let frozen: Set<Int>
    private let months: [Month]
    @State private var shown: Int?
    @State private var open: Int?
    @State private var width: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(journal: Journal, frozen: Set<Int> = []) {
        self.journal = journal
        self.frozen = frozen
        months = journal.months
        _shown = State(initialValue: Month(containing: journal.today).index)
    }

    private var month: Month { months.first { $0.index == shown } ?? months[months.count - 1] }
    private var side: CGFloat { max(0, (width - 6 * Space.xxs) / 7) }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            header
            HStack(spacing: Space.xxs) {
                ForEach(0..<7, id: \.self) { i in
                    Text(verbatim: Weekday.initials[i]).type(.label).foregroundStyle(AppColor.textMuted)
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            // Without a width all months would lie on one spot, and any of them could count as the one shown.
            if width > 0 { pages } else { Color.clear.frame(height: Size.chart) }
            FlowLayout(spacing: Space.sm) {
                ForEach([Journal.Level.started, .counted, .full], id: \.self) { legend(DaySquare(level: $0), $0.name) }
                if month.days.contains(where: frozen.contains) { legend(DaySquare(level: .none, isFrozen: true), "Frozen") }
            }
            if let open { DayFacts(number: open, day: journal[open], isFrozen: frozen.contains(open)).transition(.opacity) }
        }
        // A new month began while the app was open.
        .onChange(of: Month(containing: journal.today).index) { _, new in shown = new }
        .onChange(of: shown) { open = nil }
    }

    private func legend(_ square: DaySquare, _ name: LocalizedStringResource) -> some View {
        HStack(spacing: Space.xxs) {
            square.accessibilityHidden(true)
            Text(name).type(.label).foregroundStyle(AppColor.textMuted)
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: month.title(in: journal.today)).type(.titleSm).accessibilityAddTraits(.isHeader)
                let days = journal.sum(month.days).days
                if days > 0 {
                    Text("Days that count: \(days)").type(.bodySm).foregroundStyle(AppColor.textMuted)
                } else {
                    Text("Every break you do colours its day.").type(.bodySm).foregroundStyle(AppColor.textMuted)
                }
            }
            Spacer(minLength: 0)
            if months.count > 1 {
                arrow("chevron.left", "Month before", to: month.index - 1)
                arrow("chevron.right", "Month after", to: month.index + 1)
            }
        }
    }

    private func arrow(_ icon: String, _ label: LocalizedStringKey, to index: Int) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : .easeOut(duration: Motion.base)) { shown = index }
        } label: {
            Image(systemName: icon).fontWeight(.bold).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .frame(width: Size.touch, height: Size.touch).contentShape(.rect)
        }
        .foregroundStyle(AppColor.text)
        .buttonStyle(.plain)
        .disabled(!months.contains { $0.index == index })
        .accessibilityLabel(Text(label))
    }

    private var pages: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: 0) {
                ForEach(months, id: \.index) { month in
                    page(month).frame(width: width, alignment: .leading)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $shown)
        .defaultScrollAnchor(.trailing)
        .scrollIndicators(.hidden)
        .scrollDisabled(months.count == 1)
        .frame(height: max(0, CGFloat(month.weeks.count) * (side + Space.xxs) - Space.xxs))
        .animation(reduceMotion ? nil : .easeOut(duration: Motion.base), value: shown)
    }

    private func page(_ month: Month) -> some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            ForEach(month.weeks, id: \.lowerBound) { week in
                HStack(spacing: Space.xxs) {
                    if week.lowerBound == month.days.lowerBound {
                        ForEach(0..<month.gap, id: \.self) { _ in Color.clear.frame(width: side, height: side) }
                    }
                    ForEach(week, id: \.self) { number in square(number, of: number - month.days.lowerBound + 1, isOpen: month == self.month) }
                }
            }
        }
    }

    /// The months beside the one on screen are only pictures: nothing in them can be tapped or read.
    @ViewBuilder private func square(_ number: Int, of date: Int, isOpen: Bool) -> some View {
        let level = journal[number].level, isFrozen = frozen.contains(number)
        let state: LocalizedStringResource = isFrozen ? "Frozen" : level.name
        let name = number.dayDate.formatted(Date.gmt.day().month(.wide))
        let square = DaySquare(level: level, isFrozen: isFrozen, number: date.formatted(), side: side)
            .overlay {
                if number == open || number == journal.today {
                    RoundedRectangle(cornerRadius: Radius.sm)
                        .strokeBorder(number == open ? AppColor.accentInk : AppColor.text, lineWidth: Stroke.strong)
                }
            }
        if isOpen, level > .none || isFrozen {
            Button {
                withAnimation(reduceMotion ? nil : .easeOut(duration: Motion.base)) { open = open == number ? nil : number }
            } label: { square }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: "\(name), \(String(localized: state))"))
                .accessibilityAddTraits(number == open ? .isSelected : [])
                .accessibilityIdentifier("day \(number - journal.today)")
        } else {
            square.accessibilityElement(children: .ignore)
                .accessibilityLabel(number < journal.today ? Text("\(name), no breaks") : number == journal.today ? Text("\(name), today") : Text("\(name), to come"))
                .accessibilityIdentifier("day \(number - journal.today)")
                .accessibilityHidden(!isOpen)
        }
    }
}

/// What was done on one day.
private struct DayFacts: View {
    let number: Int
    let day: Journal.Day
    let isFrozen: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(verbatim: number.dayDate.formatted(Date.gmt.weekday(.wide).day().month(.wide)).startingBig)
                .type(.bodyStrong)
            if isFrozen { Text("A freeze kept your streak").type(.bodySm) }
            // Nobody is reminded of a day without any.
            if day.tally.slots > 0, day.breaks > 0 || !isFrozen {
                Fact(value: "\(day.tally.completed)/\(day.tally.slots)", label: "Breaks")
            }
            if day.extra > 0 { Fact(value: day.extra.formatted(), label: "Extra breaks") }
            MoveFacts(squats: day.squats, pushups: day.pushups, steps: day.steps)
        }
        .panel(radius: Radius.md)
    }
}

/// Only what there is.
struct MoveFacts: View {
    let squats: Int
    let pushups: Int
    let steps: Int

    var body: some View {
        if squats > 0 { Fact(value: squats.formatted(), label: "Squats") }
        if pushups > 0 { Fact(value: pushups.formatted(), label: "Push-ups") }
        if steps > 0 { Fact(value: steps.formatted(), label: "Steps") }
    }
}

extension Month {
    /// The year only when it is another one.
    func title(in today: Int) -> String {
        let isThisYear = year == Month(containing: today).year
        return date.formatted(isThisYear ? Date.gmt.month(.wide) : Date.gmt.month(.wide).year()).startingBig
    }
}

/// Breaks as bars: this week's days, or this month's weeks. Every bar has its number.
struct BreakBars: View {
    struct Bar: Identifiable {
        let id: Int
        let label: String
        let spoken: String
        let value: Int
        /// The day counts, so it has the full colour. Weeks always have it.
        let isFull: Bool
    }

    let journal: Journal
    @State private var period = Journal.Period.week
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            let layout = typeSize > .large
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.xs)) : AnyLayout(HStackLayout(spacing: Space.xs))
            layout {
                title.frame(maxWidth: .infinity, alignment: .leading)
                chips.layoutPriority(1)
            }
            VStack(alignment: .leading, spacing: Space.sm) {
                // A new period grows from the ground again.
                Rising { chart(bars, $0) }.id(period)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Breaks: \(bars.reduce(0) { $0 + $1.value })").type(.bodyStrong)
                    if let more = journal.more(in: period) {
                        Text(period == .week ? "\(more) more than at this point last week" : "\(more) more than at this point last month")
                            .type(.bodySm).foregroundStyle(AppColor.accentInk)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            .panel()
        }
    }

    private var title: some View {
        Text(period == .week ? "This week" : "This month").type(.titleSm).accessibilityAddTraits(.isHeader)
    }

    private var chips: some View {
        ChoiceChips(label: "Show", options: Journal.Period.allCases, selection: $period) {
            $0 == .week ? String(localized: "Week") : String(localized: "Month")
        }
    }

    private var bars: [Bar] {
        switch period {
        case .week:
            journal.week.enumerated().map { i, day in
                Bar(
                    id: day, label: Weekday.initials[i], spoken: Weekday.fullNames[i], value: journal[day].breaks,
                    isFull: journal[day].level >= .counted)
            }
        case .month:
            Month(containing: journal.today).weeks.map { week in
                let first = week.lowerBound.dayDate, last = (week.upperBound - 1).dayDate
                let days = Date.gmt.day()
                return Bar(
                    id: week.lowerBound,
                    label: week.count == 1 ? first.formatted(days) : "\(first.formatted(days))–\(last.formatted(days))",
                    spoken: week.count == 1 ? first.formatted(Date.gmt.day().month(.wide)) : week.dates(.wide),
                    value: journal.sum(week).breaks, isFull: true)
            }
        }
    }

    /// The full height. On a day it stands for all of its breaks.
    private var top: Int {
        let best = bars.max { $0.value < $1.value }
        return max(1, best?.value ?? 0, period == .week ? best.map { journal[$0.id].tally.slots } ?? 0 : 0)
    }

    @ViewBuilder private func chart(_ bars: [Bar], _ progress: Double) -> some View {
        if typeSize.isAccessibilitySize {
            // Lying down there is room for large text.
            VStack(alignment: .leading, spacing: Space.xs) {
                ForEach(bars) { bar in
                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Text(verbatim: period == .week ? bar.spoken.startingBig : bar.label)
                            Spacer(minLength: Space.xs)
                            if bar.value > 0 { Text(verbatim: bar.value.formatted()).type(.bodyStrong) }
                        }
                        .type(.bodySm)
                        GeometryReader { space in
                            Capsule().fill(color(bar)).frame(width: length(bar, of: space.size.width) * progress)
                        }
                        .frame(height: Size.progress)
                    }
                    .modifier(Spoken(bar: bar))
                }
            }
        } else {
            HStack(alignment: .bottom, spacing: Space.xs) {
                ForEach(bars) { bar in
                    VStack(spacing: Space.xxs) {
                        if bar.value > 0 { CountingNumber(Double(bar.value) * progress).type(.label) }
                        UnevenRoundedRectangle(topLeadingRadius: Space.xxs, topTrailingRadius: Space.xxs)
                            .fill(color(bar))
                            .frame(height: max(Stroke.strong, length(bar, of: Size.chart) * progress))
                        Text(verbatim: bar.label).type(.label).foregroundStyle(AppColor.textMuted).lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                    .modifier(Spoken(bar: bar))
                }
            }
        }
    }

    private struct Spoken: ViewModifier {
        let bar: Bar

        func body(content: Content) -> some View {
            content.accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: bar.spoken))
                .accessibilityValue(Text("Breaks: \(bar.value)"))
        }
    }

    private func color(_ bar: Bar) -> Color {
        bar.value == 0 ? AppColor.border : bar.isFull ? AppColor.accent : AppColor.accentSoft
    }

    private func length(_ bar: Bar, of whole: CGFloat) -> CGFloat {
        max(Stroke.strong, whole * CGFloat(bar.value) / CGFloat(top))
    }
}

extension Range<Int> {
    /// From the first to the last day.
    func dates(_ month: Date.IntervalFormatStyle.Symbol.Month) -> String {
        let style = Date.IntervalFormatStyle(timeZone: .gmt).day().month(month)
        return (lowerBound.dayDate..<(upperBound - 1).dayDate).formatted(style)
    }
}
