import Core
import Storage
import SwiftUI

struct CountdownCard: View {
    enum Content {
        case counting(String), due, noneLeft, startsTomorrow, restDay

        /// Nothing rings any more today.
        var isQuiet: Bool {
            switch self {
            case .counting, .due: false
            case .noneLeft, .startsTomorrow, .restDay: true
            }
        }
    }

    let content: Content
    /// What the next break asks for, when that is not always the same.
    var next: String?
    /// Said on the button when no break is left.
    var extra: LocalizedStringKey = "Do an extra set"
    /// Takes the next break now, or an extra one when none is left today.
    var onStart: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text("Up next").type(.label).foregroundStyle(AppColor.textMuted)
            switch content {
            case .counting(let time):
                // As wide as the card lets it be: with hours, or in large text, it gets smaller and not longer.
                Text(verbatim: time).type(.clock, control: true).monospacedDigit().lineLimit(1).minimumScaleFactor(0.3)
                    .frame(maxWidth: .infinity)
                if let next { Text(verbatim: next).type(.titleSm) }
            case .due: Text("Break is due").type(.titleSm)
            case .noneLeft: Text("That's it for today").type(.titleSm)
            case .startsTomorrow:
                Text("Today is done").type(.titleSm)
                Text("Your new schedule starts tomorrow.").type(.bodySm).foregroundStyle(AppColor.textMuted)
            case .restDay: Text("Rest day").type(.titleSm)
            }
            if let onStart { AppButton(isDue ? "Start now" : content.isQuiet ? extra : "Begin early", fill: true, action: onStart) }
        }
        .panel()
    }

    private var isDue: Bool { if case .due = content { true } else { false } }
}

/// In place of the countdown while nothing rings.
struct HoldCard: View {
    let hold: Hold
    let onEnd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(hold.isFromCalendar ? "Busy in your calendar" : "As you asked")
                .type(.label).foregroundStyle(AppColor.textMuted)
            Text("Quiet until \(hold.until.formatted(date: .omitted, time: .shortened))").type(.titleSm)
            Text(hold.hasBreak ? "Then your break comes." : hold.outlastsWork ? "Your work day is over by then, so no break comes after it." : "No break is waiting.")
                .type(.bodySm).foregroundStyle(AppColor.textMuted)
            AppButton("It's over", fill: true, action: onEnd)
        }
        .panel()
    }
}

struct StatTile: View {
    let value: String
    let label: LocalizedStringResource
    var highlight = false

    /// A long word would break in a narrow tile, so it is smaller: "Agachamentos".
    private var isLong: Bool { String(localized: label).split(separator: " ").contains { $0.count > 8 } }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: value).type(.number).foregroundStyle(highlight ? AppColor.onStreakSoft : AppColor.text)
            Text(label).type(isLong ? .label : .bodySm)
                .foregroundStyle(highlight ? AppColor.onStreakSoft : AppColor.textMuted)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .panel(highlight ? AppColor.streakSoft : AppColor.surface, radius: Radius.md)
        .accessibilityElement(children: .combine)
    }
}

/// Side by side, four of them two by two, or stacked when the text is larger than usual.
/// Put `StatTile`s inside.
struct StatStrip<Tiles: View>: View {
    @ViewBuilder let tiles: Tiles
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group(subviews: tiles) { all in
            // Four in a row are so narrow that "Breaks" and "0/16" would break in the middle.
            let columns = typeSize > .large ? 1 : all.count == 4 ? 2 : max(all.count, 1)
            VStack(spacing: Space.xs) {
                ForEach(Array(stride(from: 0, to: all.count, by: columns)), id: \.self) { first in
                    HStack(spacing: Space.xs) { all[first..<min(first + columns, all.count)] }
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// State is carried by the icon and the ring as well as the colour.
struct WeekStrip: View {
    struct Day {
        let name: String
        let initial: String
        let mark: DayMark
    }

    let days: [Day]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(days, id: \.name) { day in
                VStack(spacing: Space.xxs) {
                    circle(day.mark).frame(width: Size.day, height: Size.day)
                    // Initial only: the full name is spoken and never clips.
                    Text(verbatim: day.initial).type(.label).foregroundStyle(AppColor.textMuted)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken(day))
            }
        }
    }

    @ViewBuilder private func circle(_ mark: DayMark) -> some View {
        switch mark {
        case .counted:
            Circle().fill(AppColor.streakSoft).overlay {
                Image(systemName: "checkmark").fontWeight(.bold).foregroundStyle(AppColor.onStreakSoft)
                    .dynamicTypeSize(.large)
            }
        case .frozen:
            Circle().fill(AppColor.iceSoft).overlay {
                Image(systemName: "snowflake").fontWeight(.bold).foregroundStyle(AppColor.onIceSoft)
                    .dynamicTypeSize(.large)
            }
        case .notCounted:
            Circle().fill(AppColor.surface).overlay {
                Image(systemName: "minus").fontWeight(.bold).foregroundStyle(AppColor.textMuted)
                    .dynamicTypeSize(.large)
            }
        case .upcoming: Circle().fill(AppColor.surface)
        case .today: Circle().strokeBorder(AppColor.accentInk, lineWidth: Stroke.strong)
        case .rest: Circle().strokeBorder(AppColor.border, lineWidth: Stroke.thin)
        }
    }

    private func spoken(_ day: Day) -> Text {
        switch day.mark {
        case .counted: Text("\(day.name), counted")
        case .frozen: Text("\(day.name), frozen")
        case .notCounted: Text("\(day.name), not counted")
        case .today: Text("\(day.name), today")
        case .upcoming: Text("\(day.name), to come")
        case .rest: Text("\(day.name), no breaks")
        }
    }
}

struct ProgressTrack: View {
    let done: Int
    let total: Int
    var color = AppColor.accentInk
    var track = AppColor.border
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let fraction = total > 0 ? min(max(Double(done) / Double(total), 0), 1) : 0
        Capsule().fill(track)
            .overlay(alignment: .leading) {
                GeometryReader { space in
                    Capsule().fill(color).frame(width: space.size.width * fraction)
                }
            }
            .frame(height: Size.progress)
            .animation(reduceMotion ? nil : .easeOut(duration: Motion.base), value: fraction)
            .accessibilityElement()
            .accessibilityLabel("Progress")
            .accessibilityValue(Text(fraction, format: .percent.precision(.fractionLength(0))))
    }
}

struct ChallengeCard: View {
    let label: LocalizedStringKey
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let done: Int
    let total: Int
    let progress: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(label).type(.label).foregroundStyle(AppColor.textMuted)
            Text(title).type(.titleSm)
            Text(detail).type(.bodySm).foregroundStyle(AppColor.textMuted)
            ProgressTrack(done: done, total: total).accessibilityHidden(true)
            Text(progress).type(.bodySm)
        }
        .panel()
        .accessibilityElement(children: .combine)
    }
}

/// An earned medal. Tapped, it tells when and what for.
struct Medal: View {
    let award: Award
    let figure: String
    /// nil when the figure says it all.
    let name: String?
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: Space.xxs) {
                MedalPicture(award: award)
                // One thing to a screen reader: the button's own label says it all.
                VStack(spacing: Space.xxs) {
                    Text(verbatim: figure).type(.bodyStrong)
                    if let name { Text(verbatim: name).type(.label).foregroundStyle(AppColor.textMuted) }
                }
                .accessibilityHidden(true)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("\(title), earned"))
    }
}

/// A medal still to come: what is left, and how far it is.
struct GoalRow: View {
    let award: Award
    let title: String
    let left: String
    let done: Int
    let total: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: Space.sm) {
                MedalPicture(award: award, side: Size.medalRow, earned: false)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(verbatim: title).type(.bodyStrong)
                    Text(verbatim: left).type(.bodySm).foregroundStyle(AppColor.textMuted)
                    ProgressTrack(done: done, total: total).accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: Size.touch, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}
