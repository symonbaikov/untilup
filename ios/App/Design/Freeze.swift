import Core
import SwiftUI

/// Bolts on the way to the next freeze. The count is said in words beside it.
struct BoltRow: View {
    let bolts: Int
    var total = DayStreak.boltsAFreeze

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<total, id: \.self) { i in
                Image(systemName: "bolt.fill").resizable().scaledToFit()
                    .foregroundStyle(i < bolts ? AppColor.accent : AppColor.border)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: Size.icon)
        .accessibilityHidden(true)
    }
}

/// What is in stock, and how far the next one is.
struct FreezePanel: View {
    let streak: DayStreak
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            line("Freezes in stock", streak.freezes, of: DayStreak.mostFreezes) {
                HStack(spacing: Space.xxs) {
                    ForEach(0..<DayStreak.mostFreezes, id: \.self) { i in
                        Image(systemName: "snowflake").fontWeight(.bold)
                            .foregroundStyle(i < streak.freezes ? AppColor.ice : AppColor.border)
                    }
                }
            }
            Divider().overlay(AppColor.border)
            if streak.isFull {
                Text("That is the most. Bolts count again once a freeze is used.")
                    .type(.bodySm).foregroundStyle(AppColor.textMuted)
            } else {
                line("Bolts for the next freeze", streak.bolts, of: DayStreak.boltsAFreeze) {}
                BoltRow(bolts: streak.bolts)
            }
        }
        .panel(radius: Radius.md)
        .accessibilityElement(children: .combine)
    }

    private func line(
        _ label: LocalizedStringKey, _ count: Int, of total: Int, @ViewBuilder icons: () -> some View
    ) -> some View {
        let layout = typeSize > .xxLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: Space.xs))
        return layout {
            Text(label).type(.bodySm).frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: Space.xs) {
                icons().accessibilityHidden(true)
                Text("\(count) of \(total)").type(.bodyStrong)
            }
            .layoutPriority(1)
        }
    }
}

/// Ice grows over the streak that a freeze has kept. Part of the page, so nothing has to be answered.
/// Dark in both schemes, or the ice would not be seen.
struct FrozenStreakCard: View {
    let streak: Int
    let days: [Int]
    let left: Int
    let onClose: () -> Void
    @State private var progress: Double
    @State private var landings = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// `isNew`: false when the ice was seen, and only stands there.
    init(streak: Int, days: [Int], left: Int, isNew: Bool, onClose: @escaping () -> Void) {
        self.streak = streak
        self.days = days
        self.left = left
        self.onClose = onClose
        _progress = State(initialValue: isNew ? 0 : 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                RadialGradient(
                    colors: [.clear, AppColor.ice.opacity(0.4)], center: .center, startRadius: Size.touch,
                    endRadius: Size.medalStage * 0.7)
                    .opacity(progress)
                Ice(progress: progress).stroke(AppColor.ice, style: StrokeStyle(lineWidth: Stroke.strong, lineCap: .round))
                VStack(spacing: 0) {
                    ZStack {
                        Text(verbatim: "\(streak)").foregroundStyle(AppColor.accentInk).opacity(1 - progress).accessibilityHidden(true)
                        Text(verbatim: "\(streak)").foregroundStyle(AppColor.ice).opacity(progress)
                    }
                    .type(.display)
                    Text("Day streak").type(.bodySm)
                }
                // Large words reach into the ice.
                .background { Capsule().fill(AppColor.surface).padding(-Space.xs).blur(radius: Space.xs) }
                .padding(.vertical, Space.xl)
            }
            .frame(maxWidth: .infinity)
            .clipped()
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text("A freeze kept your streak").type(.bodyStrong)
                Text("Used for \(dates). Freezes left: \(left).").type(.bodySm).foregroundStyle(AppColor.textMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.md)
        }
        .accessibilityElement(children: .combine)
        .overlay(alignment: .topTrailing) {
            Button(action: onClose) {
                Image(systemName: "xmark").fontWeight(.bold).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .frame(width: Size.touch, height: Size.touch)
                    .background { Circle().fill(AppColor.surface).padding(Space.xs) }
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Close"))
        }
        .background(AppColor.surface)
        .clipShape(.rect(cornerRadius: Radius.lg))
        .foregroundStyle(AppColor.text)
        .environment(\.colorScheme, .dark)
        .sensoryFeedback(.impact(flexibility: .rigid), trigger: landings)
        .onAppear {
            guard progress == 0 else { return }
            if reduceMotion { return progress = 1 }
            // Not while the launch screen still fades.
            withAnimation(.easeOut(duration: Motion.freeze).delay(Motion.base * 2)) { progress = 1 } completion: { landings += 1 }
        }
    }

    private var dates: String {
        if days.count == 1 { return days[0].dayDate.formatted(Date.gmt.weekday(.wide).day().month(.wide)) }
        return days.map { $0.dayDate.formatted(Date.gmt.day().month(.wide)) }.formatted(.list(type: .and))
    }
}

/// Needles that grow from the edges, each with smaller ones at its sides.
private struct Ice: Shape {
    var progress: Double
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        // Where on the edge, which way in degrees, how long in heights of the card, and when it begins.
        let roots: [(x: Double, y: Double, angle: Double, length: Double, start: Double)] = [
            (0, 0, 32, 0.8, 0), (1, 0, 150, 0.75, 0.05), (0, 1, -35, 0.75, 0.1), (1, 1, -146, 0.85, 0),
            (0, 0.5, 4, 0.42, 0.3), (1, 0.45, 176, 0.4, 0.35), (0.3, 0, 78, 0.3, 0.4), (0.72, 1, -98, 0.32, 0.35),
            (0.28, 1, -80, 0.24, 0.5), (0.7, 0, 100, 0.22, 0.5),
        ]
        for root in roots {
            grow(
                from: CGPoint(x: rect.minX + root.x * rect.width, y: rect.minY + root.y * rect.height),
                angle: root.angle * .pi / 180, length: root.length * rect.height, start: root.start, time: 0.5, twigs: 2,
                in: &path)
        }
        return path
    }

    private func grow(
        from start: CGPoint, angle: Double, length: Double, start begin: Double, time: Double, twigs: Int, in path: inout Path
    ) {
        let grown = min(1, (progress - begin) / time)
        guard grown > 0 else { return }
        func point(_ share: Double) -> CGPoint {
            CGPoint(x: start.x + cos(angle) * length * share, y: start.y + sin(angle) * length * share)
        }
        path.move(to: start)
        path.addLine(to: point(grown))
        guard twigs > 0 else { return }
        for share in [0.35, 0.58, 0.8] where grown > share {
            for side in [-1.0, 1] {
                grow(
                    from: point(share), angle: angle + side * .pi / 3, length: length * 0.42 * (1.15 - share),
                    start: begin + share * time, time: time * 0.4, twigs: twigs - 1, in: &path)
            }
        }
    }
}
