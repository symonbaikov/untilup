import AlarmKit
import SwiftUI
import WidgetKit

@main
struct AlarmUIBundle: WidgetBundle {
    var body: some Widget {
        NextBreakWidget()
        BreakAlarmActivity()
    }
}

/// The ringing alert itself is drawn by the system. This covers the other states.
struct BreakAlarmActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AlarmAttributes<BreakAlarmMetadata>.self) { _ in
            Label("Movement break", systemImage: "figure.walk").padding()
        } dynamicIsland: { _ in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    Label("Movement break", systemImage: "figure.walk")
                }
            } compactLeading: {
                Image(systemName: "figure.walk")
            } compactTrailing: {
                EmptyView()
            } minimal: {
                Image(systemName: "figure.walk")
            }
        }
    }
}
