import Core
import SwiftUI

/// Settings: schedule, time off, permissions, about.
struct SettingsView: View {
    let model: AppModel
    @Environment(\.openURL) private var openURL
    @AppStorage(MedalSound.key) private var medalSound = true

    var body: some View {
        NavigationStack {
            Page(title: "Settings") {
                if let schedule = model.schedule {
                    VStack(alignment: .leading, spacing: Space.sm) {
                        Text("Schedule").type(.titleSm).accessibilityAddTraits(.isHeader)
                        Text(verbatim: schedule.dayNames)
                        Text("\(schedule.startMinute.clockTime) to \(schedule.endMinute.clockTime), every \(schedule.interval) min")
                            .foregroundStyle(AppColor.textMuted)
                        Text(verbatim: schedule.reps).foregroundStyle(AppColor.textMuted)
                        NavigationLink("Change schedule") { ScheduleView(model: model) }
                            .buttonStyle(AppButtonStyle(kind: .secondary))
                    }
                    .panel()
                    if AlarmSound.canBeChosen {
                        VStack(alignment: .leading, spacing: Space.sm) {
                            Text("Alarm sound").type(.titleSm).accessibilityAddTraits(.isHeader)
                            model.alarmSound.title.foregroundStyle(AppColor.textMuted)
                            NavigationLink("Change sound") { SoundView(model: model) }
                                .buttonStyle(AppButtonStyle(kind: .secondary))
                        }
                        .panel()
                    }
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Toggle(isOn: timeOff) { Text("Time off").type(.bodyStrong) }
                            .tint(AppColor.success)
                            .frame(minHeight: Size.touch)
                        Text(model.hidesStreaks
                            ? "Nothing rings, and this week's goal leaves these days out."
                            : "Nothing rings. Your day streak stays, and this week's goal leaves these days out.")
                            .type(.bodySm).foregroundStyle(AppColor.textMuted)
                    }
                    .panel()
                    calendarPanel
                    walkPanel
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Toggle(isOn: showsStreaks) { Text("Show streaks").type(.bodyStrong) }
                            .tint(AppColor.success)
                            .frame(minHeight: Size.touch)
                        Text("Off, the app no longer shows how many days or reps in a row you have. They are still counted, and medals stay.")
                            .type(.bodySm).foregroundStyle(AppColor.textMuted)
                    }
                    .panel()
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Toggle(isOn: showsBoar) { Text("Show the boar").type(.bodyStrong) }
                            .tint(AppColor.success)
                            .frame(minHeight: Size.touch)
                        Text("The boar comes when a break is done or a set gets hard, and sleeps on days without breaks. Off, you see a plain check mark instead.")
                            .type(.bodySm).foregroundStyle(AppColor.textMuted)
                    }
                    .panel()
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Toggle(isOn: $medalSound) { Text("Sounds with medals and in a set").type(.bodyStrong) }
                            .tint(AppColor.success)
                            .frame(minHeight: Size.touch)
                        Text("A short fanfare with a new medal, and an oink from the boar when the last push-ups get hard. Silent mode turns both off.")
                            .type(.bodySm).foregroundStyle(AppColor.textMuted)
                    }
                    .panel()
                    AlarmProofPanel(proof: model.proof, onTest: test)
                    Text("Permissions").type(.titleSm).accessibilityAddTraits(.isHeader)
                    PermissionCards(model: model, moves: schedule.moves)
                    PrivacyPanel()
                    HistoryPanel(model: model)
                }
                aboutPanel
                #if DEBUG
                DebugSection(model: model)
                #endif
            }
        }
    }

    /// The App Store wants the policy and a way to reach us inside the app. The app itself loads neither: the browser does.
    private var aboutPanel: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            Text("About this app").type(.titleSm).accessibilityAddTraits(.isHeader)
            AppButton("Privacy policy", kind: .secondary, fill: true) { openURL(Self.policy) }
                .accessibilityAddTraits(.isLink)
            AppButton("Questions and mistakes", kind: .secondary, fill: true) { openURL(Self.questions) }
                .accessibilityAddTraits(.isLink)
            Text("Both open in your browser, in English.").type(.bodySm).foregroundStyle(AppColor.textMuted)
            Text("Version \(Self.version)").type(.bodySm).foregroundStyle(AppColor.textMuted)
        }
        .panel()
    }

    private static let policy = URL(string: "https://github.com/symonbaikov/untilup/blob/main/PRIVACY.md")!
    private static let questions = URL(string: "https://github.com/symonbaikov/untilup/issues")!
    private static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"

    private var calendarPanel: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Toggle(isOn: waits) { Text("Wait for my meetings").type(.bodyStrong) }
                .tint(AppColor.success)
                .frame(minHeight: Size.touch)
                .disabled(model.calendarAccess == .denied)
            Text("A break that falls into a busy event in your calendar rings when the event ends. Whole-day events and those longer than 4 hours are left out. Only the times are read, on this phone.")
                .type(.bodySm).foregroundStyle(AppColor.textMuted)
            if model.calendarAccess == .denied {
                Text("The calendar is off for this app.").type(.bodySm)
                AppButton("Open Settings", kind: .secondary) {
                    openURL(URL(string: UIApplication.openSettingsURLString)!)
                }
            } else if waits.wrappedValue {
                Text("The calendar is read when you open the app or answer an alarm. A meeting added after that can still be interrupted.")
                    .type(.bodySm).foregroundStyle(AppColor.textMuted)
            }
        }
        .panel()
    }

    private var walkPanel: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Toggle(isOn: countsWalks) { Text("Count a walk just taken").type(.bodyStrong) }
                .tint(AppColor.success)
                .frame(minHeight: Size.touch)
                .disabled(model.stepAccess == .denied)
            Text("The alarm still rings. If the phone was on you and counted 100 steps in the last ten minutes, one tap makes that your break. It adds steps, not reps.")
                .type(.bodySm).foregroundStyle(AppColor.textMuted)
            if model.stepAccess == .denied {
                Text("Step counting is off for this app.").type(.bodySm)
                AppButton("Open Settings", kind: .secondary) {
                    openURL(URL(string: UIApplication.openSettingsURLString)!)
                }
            }
        }
        .panel()
    }

    private var countsWalks: Binding<Bool> {
        Binding(
            get: { model.countsWalks && model.stepAccess == .granted },
            set: { on in Task { await model.setCountsWalks(on) } })
    }

    private var showsStreaks: Binding<Bool> {
        Binding(get: { !model.hidesStreaks }, set: { model.setHidesStreaks(!$0) })
    }

    private var showsBoar: Binding<Bool> {
        Binding(get: { !model.hidesBoar }, set: { model.setHidesBoar(!$0) })
    }

    private var waits: Binding<Bool> {
        Binding(
            get: { model.waitsForEvents && model.calendarAccess == .granted },
            set: { on in Task { await model.setWaitsForEvents(on) } })
    }

    private var test: (() -> Void)? {
        model.alarmAccess == .granted ? { Task { await model.testAlarm() } } : nil
    }

    private var timeOff: Binding<Bool> {
        Binding(
            get: { model.schedule?.enabled == false },
            // Refused alarms show in the card below.
            set: { off in Task { _ = await model.setTimeOff(off) } })
    }
}

extension Schedule {
    fileprivate var dayNames: String {
        Weekday.shortNames.enumerated().filter { workDays.mask & (1 << $0.offset) != 0 }
            .map(\.element).formatted(.list(type: .and))
    }
}
