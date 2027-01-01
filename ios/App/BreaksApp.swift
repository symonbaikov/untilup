import Core
import EventKit
import SwiftUI

@main
struct BreaksApp: App {
    init() { EventLog.add("process started") }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if UserDefaults.standard.string(forKey: "catalog") != nil {
                CatalogPage(index: UserDefaults.standard.integer(forKey: "catalog"))
            } else {
                StartView()
            }
            #else
            StartView()
            #endif
        }
    }
}

/// The app, or why it cannot start.
struct StartView: View {
    @State private var start = Result { try AppModel.shared() }
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        switch start {
        case .success(let model): RootView(model: model)
        case .failure(let error):
            ContentUnavailableView {
                Label("Cannot start", systemImage: "exclamationmark.triangle")
            } description: {
                Text(error.localizedDescription)
            } actions: {
                AppButton("Try again") { start = Result { try AppModel.shared() } }
            }
            .screenStyle()
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { start = Result { try AppModel.shared() } }
            }
        }
    }
}

/// An open break comes before everything else, then setup and an offer to try a break, then the tabs.
struct RootView: View {
    @Bindable var model: AppModel
    @State private var tab = AppTab.today
    @State private var cameFromBackground = true
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if let current = model.current {
                switch model.step {
                case .alarm: AlarmView(model: model, record: current)
                case .mission:
                    if current.isWalk {
                        WalkView(model: model, record: current)
                    } else {
                        MissionView(model: model, record: current)
                    }
                case .done: DoneView(model: model, record: current)
                }
            } else if model.schedule == nil {
                NavigationStack {
                    #if DEBUG
                    if Demo.skipsWelcome { ScheduleView(model: model) } else { WelcomeView(model: model) }
                    #else
                    WelcomeView(model: model)
                    #endif
                }
            } else if model.asksForCalendar {
                CalendarView(model: model)
            } else if model.showsPractice {
                PracticeView(model: model)
            } else {
                AppTabs(selection: $tab) { tab in
                    switch tab {
                    case .today: TodayView(model: model)
                    case .awards: AwardsTab(model: model)
                    case .progress: ProgressTab(model: model)
                    case .settings: SettingsView(model: model)
                    }
                }
            }
        }
        .preferredColorScheme(isMidBreak || hasNewMedal ? .dark : nil)
        .alert("That did not work", isPresented: showsError) {
            Button("OK") {}
        } message: {
            Text(verbatim: model.error ?? "")
        }
        .onChange(of: isMidBreak && model.current?.graceUntil != nil, initial: true) { _, busy in
            // The phone stands on the floor untouched: it must not lock itself. It may once nobody has come for a while.
            UIApplication.shared.isIdleTimerDisabled = busy
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            // Only after the background: a system banner over the app must not count
            // as coming to it, or the alarm would silence itself.
            if phase == .background { cameFromBackground = true }
            guard phase == .active, cameFromBackground else { return }
            cameFromBackground = false
            Task { await model.activate() }
        }
        .task { await model.watchAlarms() }
        // A break left open on screen falls silent, and the phone may lock again.
        .task(id: model.current?.graceUntil) {
            guard isMidBreak, let until = model.current?.graceUntil else { return }
            let end = until.addingTimeInterval(Grace.missedAfter + 1)
            try? await Task.sleep(for: .seconds(max(0, end.timeIntervalSinceNow)))
            if !Task.isCancelled { await model.reconcile() }
        }
        // Midnight, a new time zone, a changed clock.
        .onReceive(
            NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)
        ) { _ in Task { await model.reconcile() } }
        .onReceive(
            NotificationCenter.default.publisher(for: .EKEventStoreChanged).receive(on: RunLoop.main)
        ) { _ in Task { await model.calendarChanged() } }
        #if DEBUG
        .onAppear { tab = Demo.tab }
        #endif
    }

    /// It is earned at night, whatever the phone is set to.
    private var hasNewMedal: Bool { model.current != nil && model.step == .done && model.current?.status != .busySkip && !model.newAwards.isEmpty }

    private var isMidBreak: Bool { model.current != nil && model.step != .done }

    private var showsError: Binding<Bool> {
        Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil } })
    }
}
