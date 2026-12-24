import SwiftUI

struct Notice: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var icon = "exclamationmark.triangle"
    var action: LocalizedStringKey?
    var onAction: () -> Void = {}

    var body: some View {
        HStack(alignment: .top, spacing: Space.sm) {
            RowIcon(name: icon)
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(title).type(.bodyStrong)
                Text(message).type(.bodySm)
                if let action {
                    Button(action: onAction) {
                        Text(action).type(.bodyStrong).frame(minHeight: Size.touch).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .foregroundStyle(AppColor.onWarningSoft)
        .panel(AppColor.warningSoft, radius: Radius.md)
    }
}

/// Shown when alarms had vanished from the system and were registered again.
struct AlarmsRestoredBanner: View {
    let onDismiss: () -> Void

    var body: some View {
        Notice(
            title: "Some alarms were missing",
            message: "The system no longer had them, so a break may not have rung. They are set again now.",
            action: "Got it", onAction: onDismiss)
    }
}

struct PermissionCard: View {
    enum Status { case needed, denied, granted }

    let icon: String
    let title: LocalizedStringKey
    let why: LocalizedStringKey
    let status: Status
    /// Ask, or open Settings when it was denied: iOS asks only once.
    let onAllow: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack(spacing: Space.sm) {
                RowIcon(name: icon)
                Text(title)
            }
            .type(.bodyStrong)
            Text(why).type(.bodySm).foregroundStyle(AppColor.textMuted)
            switch status {
            case .needed: AppButton("Allow", action: onAllow)
            case .denied: AppButton("Open Settings", action: onAllow)
            case .granted:
                Label("Allowed", systemImage: "checkmark").type(.bodySm).foregroundStyle(AppColor.success)
            }
        }
        .panel()
    }
}

extension View {
    /// How long the meeting takes.
    func holdDialog(isPresented: Binding<Bool>, onPick: @escaping (Int) -> Void) -> some View {
        confirmationDialog("How long?", isPresented: isPresented, titleVisibility: .visible) {
            ForEach([30, 60, 90], id: \.self) { minutes in
                Button("\(minutes) minutes") { onPick(minutes) }
            }
        } message: {
            Text("Nothing rings until then. If a break falls into this time, one is due at the end, unless your work day is over by then.")
        }
    }

    /// Always asked before a break is skipped.
    func stopDialog(isPresented: Binding<Bool>, onStop: @escaping () -> Void) -> some View {
        alert("Stop this alarm?", isPresented: isPresented) {
            Button("Stop and skip", role: .destructive, action: onStop)
            Button("Keep going", role: .cancel) {}
        } message: {
            Text("This break counts as skipped.")
        }
    }
}

enum AppTab: CaseIterable {
    case today, awards, progress, settings

    var title: LocalizedStringKey {
        switch self {
        case .today: "Today"
        case .awards: "Awards"
        case .progress: "Progress"
        case .settings: "Settings"
        }
    }

    var icon: String {
        switch self {
        case .today: "calendar"
        case .awards: "trophy"
        case .progress: "chart.bar"
        case .settings: "gearshape"
        }
    }
}

/// The system tab bar with our four tabs.
struct AppTabs<Content: View>: View {
    @Binding var selection: AppTab
    @ViewBuilder let content: (AppTab) -> Content

    var body: some View {
        TabView(selection: $selection) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                Tab(tab.title, systemImage: tab.icon, value: tab) { content(tab) }
            }
        }
        .tint(AppColor.accentInk)
    }
}
