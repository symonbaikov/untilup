import AlarmKit

/// Compiled into the app and the widget extension: both need the same type.
nonisolated struct BreakAlarmMetadata: AlarmMetadata {
    var isRepeatRing = false
}
