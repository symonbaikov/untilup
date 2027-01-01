#if DEBUG
import Core
import Storage
import Mascot
import SwiftUI

/// Every component in every state. From the bench, or: launch with `-catalog <page>`
/// and optionally `-bottom YES` to start scrolled down.
struct CatalogIndex: View {
    var body: some View {
        List(CatalogPage.titles.indices, id: \.self) { i in
            NavigationLink(CatalogPage.titles[i]) { CatalogPage(index: i) }
        }
        .navigationTitle("Components")
    }
}

struct CatalogPage: View {
    static let titles = [
        "Buttons and countdown", "Stats and medals", "Schedule", "Permissions and messages",
        "Mission", "Camera guidance", "Alarm actions", "Stop dialog", "Tabs", "Looking back",
        "Streak freeze", "Boar", "Widget", "Widget through the day",
    ]

    let index: Int
    @State private var days = 0b0011111
    @State private var interval = 45
    @State private var mission = Mission.squats
    @State private var turns: Set<Move> = [.squats, .walk]
    @State private var start = 510
    @State private var end = 525
    @State private var asking = true
    @State private var tab = AppTab.today
    @State private var story = Story(rawValue: UserDefaults.standard.string(forKey: "story") ?? "") ?? .dash
    @State private var plays = 0

    var body: some View {
        if index == 8 {
            AppTabs(selection: $tab) { Text($0.title).type(.title).screenStyle() }
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.md) { page }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Space.lg)
            }
            .defaultScrollAnchor(UserDefaults.standard.bool(forKey: "bottom") ? .bottom : .top)
            .screenStyle()
        }
    }

    private static let looks: [Glance.Look] = {
        let next = Date.now.addingTimeInterval(1500), end = Date.now.addingTimeInterval(1200), tomorrow = Date.now.addingTimeInterval(70000)
        let all: [Glance.What] = [
            .next(next), .now, .quiet(until: end), .over(counts: true, next: tomorrow), .over(counts: false, next: tomorrow),
            .dayOff(next: tomorrow), .timeOff, .silent, .unknown,
        ]
        var looks = all.map {
            var look = Glance.Look(date: .now, what: $0)
            if $0 != .silent, $0 != .unknown, $0 != .timeOff, $0 != .dayOff(next: tomorrow) { (look.completed, look.slots) = (3, 8) }
            if $0 != .silent, $0 != .unknown { look.streak = 12 }
            (look.work.squats, look.work.pushups, look.week) = (1028, 118, [980, 1204, 640, 0, 72, 1310, 1146])
            return look
        }
        // Large text and numbers, other light, and nobody in the picture.
        var soon = looks[0], night = looks[0], alone = looks[0]
        soon.isSoon = true
        night.part = .night
        (night.work, night.week) = (.init(past: [], inSteps: true), [3204, 0, 512, 0, 0, 0, 0])
        alone.hidesBoar = true
        (alone.work.squats, alone.work.pushups) = (10, 10)
        looks += [soon, night, alone]
        return looks
    }()

    /// Every picture once, in the moment it belongs to.
    private static let moments: [Glance.Look] = {
        func at(_ hour: Int, _ minute: Int) -> Date { Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: .now) ?? .now }
        func waiting(_ part: Glance.Part, _ times: [(Int, Int, turn: Int)], from done: Int) -> [Glance.Look] {
            times.enumerated().map { i, time in
                var look = Glance.Look(date: .now, what: .next(at(time.0, time.1)))
                (look.part, look.turn, look.completed, look.slots, look.streak) = (part, time.turn, done + i, 12, 16)
                return look
            }
        }
        var looks = waiting(.morning, [(8, 30, 0), (9, 15, 1), (10, 0, 2)], from: 0) + waiting(.day, [(11, 30, 0), (12, 15, 1), (13, 45, 3), (14, 30, 4), (16, 0, 6)], from: 3)
            + waiting(.evening, [(17, 30, 0), (18, 15, 1)], from: 8) + waiting(.night, [(21, 30, 0)], from: 10)
        let tomorrow = at(8, 30).addingTimeInterval(86400)
        looks += [Glance.What.next(at(15, 15)), .now, .over(counts: true, next: tomorrow), .over(counts: false, next: tomorrow), .dayOff(next: tomorrow)].map {
            var look = Glance.Look(date: .now, what: $0)
            look.streak = 16
            return look
        }
        looks[11].isSoon = true
        return looks
    }()

    private func heading(_ text: String) -> some View { Text(verbatim: text).type(.titleSm) }

    @ViewBuilder private var page: some View {
        switch index {
        case 0:
            heading("Buttons")
            AppButton("Primary", fill: true) {}
            AppButton("Secondary", kind: .secondary, fill: true) {}
            AppButton("Danger", kind: .danger, fill: true) {}
            AppButton("Text", kind: .text) {}
            AppButton("Disabled", fill: true) {}.disabled(true)
            AppButton("Loading", fill: true, loading: true) {}
            heading("Countdown")
            CountdownCard(content: .counting("1:06:44")) {}
            CountdownCard(content: .counting("27:52")) {}
            CountdownCard(content: .due)
            CountdownCard(content: .noneLeft)
            CountdownCard(content: .startsTomorrow)
            CountdownCard(content: .restDay)
            HoldCard(hold: Hold(until: .now, hasBreak: true, isFromCalendar: false)) {}
            HoldCard(hold: Hold(until: .now, hasBreak: false, isFromCalendar: true)) {}
            HoldCard(hold: Hold(until: .now, hasBreak: false, isFromCalendar: true, outlastsWork: true)) {}
        case 1:
            heading("Stats")
            StatStrip {
                StatTile(value: "4/17", label: "Breaks")
                StatTile(value: "80", label: "Reps")
                StatTile(value: "3", label: "Day streak")
            }
            StatStrip {
                StatTile(value: "0", label: "Current")
                StatTile(value: "12", label: "Best", highlight: true)
            }
            heading("Weekly goal")
            ChallengeCard(
                label: "This week", title: "Clean sweep", detail: "Finish or pass every break this week.",
                done: 2, total: 5, progress: "2 of 5 work days")
            ChallengeCard(
                label: "This week", title: "Clean sweep", detail: "Finish or pass every break this week.",
                done: 5, total: 5, progress: "All 5 work days. Earned.")
            heading("Medals")
            HStack(alignment: .top) {
                Medal(award: .reps(100), figure: "100", name: "reps", title: "100 reps") {}
                Medal(award: .climb(.montBlanc), figure: "Mont Blanc", name: "4,806 m", title: "Mont Blanc") {}
                Medal(award: .ahead, figure: "Ahead", name: nil, title: "ahead") {}
            }
            LazyVGrid(columns: Array(repeating: GridItem(), count: 5)) {
                ForEach(Award.looks, id: \.self) { MedalPicture(award: $0, side: Size.medalRow) }
            }
            GoalRow(award: .breaks(50), title: "50 breaks", left: "38 breaks to go", done: 12, total: 50) {}.panel()
        case 2:
            heading("Schedule")
            DayToggles(names: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"], mask: $days)
            ChoiceChips(label: "Interval", options: [20, 30, 45, 60], selection: $interval) { "\($0) min" }
            ChoiceChips(label: "Exercise", options: Mission.allCases, selection: $mission) {
                switch $0 {
                case .squats: "Squats"
                case .pushups: "Push-ups"
                case .both: "Both"
                case .walk: "Walk"
                case .turns: "A different one each time"
                }
            }
            ToggleChips(label: "Turns", options: Move.allCases, selection: $turns) { "\($0)" }
            TimeField(label: "Starts", minute: $start)
            TimeField(
                label: "Ends", minute: $end,
                error: end - start > interval ? nil : "Make the day longer than one interval.")
            heading("Week")
            WeekStrip(days: zip(
                ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"],
                [DayMark.counted, .notCounted, .counted, .today, .upcoming, .rest, .rest]
            ).map { WeekStrip.Day(name: $0, initial: String($0.prefix(1)), mark: $1) })
        case 3:
            heading("Permissions")
            PermissionCard(
                icon: "alarm", title: "Alarms", why: "Needed to ring on time, even in silent mode.",
                status: .needed) {}
            PermissionCard(
                icon: "alarm", title: "Alarms", why: "Alarms are off, so no break can ring. Turn them on in Settings.",
                status: .denied) {}
            PermissionCard(
                icon: "camera", title: "Camera", why: "Counts your reps. Video stays on this phone.",
                status: .granted) {}
            heading("Messages")
            AlarmsRestoredBanner {}
            Notice(title: "Pass used", message: "Your streak is safe. One pass left today.")
            AlarmProofPanel(proof: Self.proof) {}
            AlarmProofPanel(proof: AlarmProof())
        case 4:
            heading("Mission over camera")
            wall {
                MissionPanel(
                    rows: [
                        .init(exercise: .squats, done: 3, target: 10),
                        .init(exercise: .pushups, done: 10, target: 10),
                    ], graceSeconds: 74)
                HStack {
                    SkeletonOverlay(frame: Self.pose, tracking: true)
                    SkeletonOverlay(frame: Self.pose, tracking: false)
                }
                .frame(height: 260)
                AppButton("Can't right now (\(2) left)", kind: .onCamera, fill: true) {}
                HandCounter(exercises: [.squats]) { _ in }
            }
        case 5:
            heading("Camera guidance")
            wall {
                ForEach(
                    [
                        CameraProblem.noPermission, .noCamera, .stopped, .lowLight, .pose(.showShoulders), .pose(.showLegs),
                        .pose(.standStill), .pose(.getDown), .pose(.moveBack), .pose(.faceCamera),
                    ], id: \.self
                ) { CameraGuidance(problem: $0) }
            }
        case 6:
            heading("Alarm actions, always dark")
            VStack(spacing: Space.md) {
                Text("Up you get").type(.title)
                ForEach(Exercise.allCases, id: \.self) {
                    Text($0.placement).type(.body).multilineTextAlignment(.center)
                }
                AppButton("Start the set", fill: true) {}
                AppButton("Can't right now (\(2) left)", kind: .secondary, fill: true) {}
                AppButton("Stop and skip", kind: .text, fill: true) {}
            }
            .foregroundStyle(AppColor.text)
            .padding(Space.md)
            .background(AppColor.bg)
            .environment(\.colorScheme, .dark)
        case 9:
            heading("Today's ring")
            HStack {
                DayRing(done: 0, total: 8)
                DayRing(done: 5, total: 8)
                DayRing(done: 8, total: 8)
            }
            heading("Month and bars")
            MonthCalendar(journal: Self.journal)
            BreakBars(journal: Self.journal)
            heading("Facts")
            VStack(alignment: .leading, spacing: Space.sm) {
                Fact(value: "8/8", label: "Breaks")
                FactRow(label: "Best day", value: "Tuesday, 8 breaks", detail: "About 125 storeys up")
            }
            .panel()
        case 10:
            heading("Streak freeze")
            FrozenStreakCard(streak: 24, days: [20_810], left: 1, isNew: false) {}
            FreezePanel(streak: DayStreak(freezes: 1, bolts: 7))
            FreezePanel(streak: DayStreak(freezes: 2))
            WeekStrip(days: zip(
                ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"],
                [DayMark.counted, .frozen, .counted, .today, .upcoming, .rest, .rest]
            ).map { WeekStrip.Day(name: $0, initial: String($0.prefix(1)), mark: $1) })
            MonthCalendar(journal: Self.journal, frozen: [Self.journal.today - 11])
        case 11:
            heading("Boar")
            // Every story: tap to see it, once more to see it again.
            BoarStage(story: story, over: Space.xxl * 2).id(plays).padding(.horizontal, -Space.lg)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: Size.medal))], spacing: Space.xs) {
                ForEach(Story.allCases, id: \.self) { one in
                    AppButton(LocalizedStringKey(one.rawValue), kind: one == story ? .primary : .secondary) {
                        story = one
                        plays += 1
                    }
                }
            }
            HStack(alignment: .bottom, spacing: Space.md) {
                Boar().frame(width: Size.medal, height: Size.medal)
                Boar().frame(width: Size.medalRow, height: Size.medalRow)
            }
            CountdownCard(content: .restDay) {}.boar(.sleep, mane: 1)
        case 12:
            heading("Widget")
            ForEach(Self.looks.indices, id: \.self) { i in
                let look = Self.looks[i], ground = GlanceArt(look).ground, corners = RoundedRectangle(cornerRadius: Radius.lg)
                HStack(alignment: .top, spacing: Space.sm) {
                    GlanceView(look: look, place: .square).frame(width: 158, height: 158).background(ground).clipShape(corners)
                    VStack(alignment: .leading, spacing: Space.sm) {
                        GlanceView(look: look, place: .lockScreen).frame(width: 160, height: 72)
                        GlanceView(look: look, place: .line)
                    }
                }
                GlanceView(look: look, place: .wide).frame(height: 158).background(ground).clipShape(corners)
                GlanceView(look: look, place: .tall).frame(height: 354).background(ground).clipShape(corners)
            }
        case 13:
            LazyVGrid(columns: [GridItem(.fixed(170)), GridItem(.fixed(170))], spacing: Space.sm) {
                ForEach(Self.moments.indices, id: \.self) { i in
                    GlanceView(look: Self.moments[i], place: .square).frame(width: 170, height: 170)
                        .background(GlanceArt(Self.moments[i]).ground).clipShape(.rect(cornerRadius: Radius.lg))
                }
            }
        default:
            heading("Stop dialog")
            AppButton("Stop and skip", kind: .text) { asking = true }
                .stopDialog(isPresented: $asking) {}
        }
    }

    /// Worst case behind the scrim: a white wall.
    private func wall(@ViewBuilder _ content: () -> some View) -> some View {
        VStack(spacing: Space.sm) { content() }.padding(Space.sm).background(.white)
    }

    private static let proof: AlarmProof = {
        var proof = AlarmProof()
        proof.next = .now.addingTimeInterval(1200)
        proof.lastAnswer = .now
        proof.lastWasTest = true
        proof.test = .now.addingTimeInterval(-90)
        return proof
    }()

    private static let journal: Journal = {
        let first = Month(year: 2026, number: 12).days.lowerBound
        let done = [5, 8, 6, 8, 2, 7, 8, 4, 0, 3, 7, 0, 4, 8, 4, 5, 3, 7, 8, 4, 6, 8, 5]
        return Journal(
            days: Dictionary(uniqueKeysWithValues: done.enumerated().filter { $1 > 0 }.map { i, breaks in
                (first + i, Journal.Day(
                    tally: DayTally(slots: 8, completed: breaks, busySkips: 0), breaks: breaks, squats: breaks * 10))
            }),
            today: first + done.count - 1)
    }()

    private static let pose: PoseFrame = {
        let points: [(JointName, Double, Double)] = [
            (.leftShoulder, 0.38, 0.15), (.rightShoulder, 0.62, 0.15), (.leftElbow, 0.22, 0.38),
            (.rightElbow, 0.78, 0.38), (.leftWrist, 0.45, 0.25), (.rightWrist, 0.55, 0.25),
            (.leftHip, 0.40, 0.55), (.rightHip, 0.60, 0.55), (.leftKnee, 0.26, 0.62),
            (.rightKnee, 0.74, 0.62), (.leftAnkle, 0.30, 0.95), (.rightAnkle, 0.70, 0.95),
        ]
        return PoseFrame(time: 0, joints: Dictionary(uniqueKeysWithValues: points.map {
            ($0.0, Joint(x: $0.1 * 9 / 16, y: $0.2, confidence: 1))
        }))
    }()
}
#endif
