import Core
import Storage
import SwiftUI

extension Journal.Year: @retroactive Identifiable {
    public var id: Int { number }
}

/// From the middle of December to the end of January.
struct YearCard: View {
    let year: Journal.Year
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Your \(year.name)").type(.titleSm).foregroundStyle(AppColor.accentInk)
                    Text("Look back").type(.bodySm)
                }
                Spacer(minLength: Space.xs)
                Image(systemName: "chevron.right").fontWeight(.bold).accessibilityHidden(true)
            }
            .panel()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(AppColor.text)
        .environment(\.colorScheme, .dark)
    }
}

/// The year on a few pages, one big number each.
struct YearReview: View {
    private enum Page: Hashable { case breaks, days, moves, medals }

    let year: Journal.Year
    let journal: Journal
    let medals: [GivenAward]
    @State private var page: Page? = .breaks
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var pages: [Page] {
        [.breaks, .days] + (year.sum.reps + year.sum.steps > 0 ? [.moves] : []) + (medals.isEmpty ? [] : [.medals])
    }

    private var isLast: Bool { page == pages.last }

    var body: some View {
        VStack(spacing: Space.md) {
            HStack {
                Text("Your \(year.name)").type(.titleSm).accessibilityAddTraits(.isHeader)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").fontWeight(.bold).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .frame(width: Size.touch, height: Size.touch).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Close"))
            }
            .padding(.horizontal, Space.lg)
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(pages, id: \.self) { page in
                        ScrollView {
                            VStack(alignment: .leading, spacing: Space.md) { content(page) }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, Space.lg)
                        }
                        .scrollBounceBehavior(.basedOnSize)
                        // In the middle of the screen, as long as it fits.
                        .defaultScrollAnchor(.center, for: .alignment)
                        .containerRelativeFrame(.horizontal)
                        .accessibilityHidden(page != self.page)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $page)
            .scrollIndicators(.hidden)
            HStack(spacing: Space.xs) {
                ForEach(pages, id: \.self) { page in
                    Capsule().fill(page == self.page ? AppColor.accent : AppColor.border)
                        .frame(width: page == self.page ? Size.icon : Size.progress, height: Size.progress)
                }
            }
            .accessibilityHidden(true)
            AppButton(isLast ? "Got it" : "Continue", fill: true) { isLast ? dismiss() : turn() }
                .padding(.horizontal, Space.lg)
        }
        .padding(.vertical, Space.md)
        .screenStyle()
        .environment(\.colorScheme, .dark)
    }

    private func turn() {
        guard let at = pages.firstIndex(where: { $0 == page }), at + 1 < pages.count else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: Motion.base)) { page = pages[at + 1] }
    }

    @ViewBuilder private func content(_ page: Page) -> some View {
        switch page {
        case .breaks:
            big(year.sum.breaks, "Breaks")
            YearPicture(year: year.number, journal: journal)
            if let since = year.since {
                Text("Since \(since.dayDate.formatted(Date.gmt.day().month(.wide)))").foregroundStyle(AppColor.textMuted)
            }
        case .days:
            big(year.sum.days, "Days that count")
            FactRow(label: "Best month", value: "\(year.bestMonth.date.formatted(Date.gmt.month(.wide)).startingBig), \(year.bestMonthDays.days)")
            if let best = year.sum.best {
                FactRow(label: "Best day", value: "\(best.day.dayDate.formatted(Date.gmt.day().month(.wide))), \(best.breaks.breaks)")
            }
        case .moves:
            if year.sum.reps > 0 { big(year.sum.reps, "Reps") } else { big(year.sum.steps, "Steps") }
            MoveRows(sum: year.sum)
            if let climb = Award.Climb.passed(by: year.sum.squats) {
                HStack(spacing: Space.sm) {
                    MedalPicture(award: .climb(climb))
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text("Your squats, stacked up: about \(Award.length(Double(Award.Climb.metres(of: year.sum.squats)), .meters))")
                            .type(.bodyStrong)
                        Text(verbatim: "\(Award.climb(climb).title()): \(Award.length(Double(climb.metres), .meters))")
                            .type(.bodySm).foregroundStyle(AppColor.textMuted)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        case .medals:
            big(medals.count, "Medals")
            FlowLayout { ForEach(medals, id: \.self) { MedalPicture(award: $0.award) } }
        }
    }

    private func big(_ value: Int, _ label: LocalizedStringKey) -> some View {
        Rising(taps: true) { progress in
            VStack(alignment: .leading, spacing: 0) {
                Text(label).type(.titleSm)
                CountingNumber(Double(value) * progress).type(.display).foregroundStyle(AppColor.accentInk)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityValue(Text(verbatim: value.formatted()))
    }
}

/// All days of a year, a row for each month since the first break: the time before it is nobody's gap.
/// Only to look at: the numbers are beside it.
private struct YearPicture: View {
    let year: Int
    let journal: Journal

    private var months: [Month] { journal.months.filter { $0.year == year } }

    var body: some View {
        Rising { progress in
            Grid(horizontalSpacing: Stroke.strong, verticalSpacing: Stroke.strong) {
                ForEach(Array(months.enumerated()), id: \.offset) { row, month in
                    GridRow {
                        Text(verbatim: month.date.formatted(Date.gmt.month(.narrow))).type(.label, control: true)
                            .foregroundStyle(AppColor.textMuted).dynamicTypeSize(...DynamicTypeSize.large)
                        ForEach(0..<31, id: \.self) { i in
                            let day = month.days.lowerBound + i
                            // The first month comes first.
                            let isThere = progress * Double(months.count) > Double(row)
                            RoundedRectangle(cornerRadius: Stroke.strong)
                                .fill(month.days.contains(day) ? color(isThere ? journal[day].level : .none) : .clear)
                                .aspectRatio(1, contentMode: .fit)
                        }
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func color(_ level: Journal.Level) -> Color {
        switch level {
        case .none: AppColor.surface
        case .started, .counted: AppColor.accentSoft
        case .full: AppColor.accent
        }
    }
}

extension Journal.Year {
    /// "2026", never "2,026".
    var name: String { String(number) }
}
