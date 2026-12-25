import AVFAudio
import SwiftUI

/// What the alarms sound like: one for all of them.
struct SoundView: View {
    let model: AppModel
    @State private var preview = SoundPreview()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Page(title: "Alarm sound") {
            Text("Every break rings with this sound, over and over until you answer.")
            ForEach(AlarmSound.all) { sound in
                VStack(alignment: .leading, spacing: Space.xs) {
                    choice(sound)
                    if let file = sound.file {
                        let plays = preview.playing == file
                        AppButton(plays ? "Stop" : "Listen", kind: .secondary) {
                            if plays { preview.stop() } else { preview.play(file) }
                        }
                        // There is one with each sound.
                        .accessibilityValue(sound.title)
                    }
                }
                .panel()
            }
            VStack(alignment: .leading, spacing: Space.sm) {
                Text("Hear it as an alarm").type(.titleSm).accessibilityAddTraits(.isHeader)
                Text("A real alarm with the sound you chose, as loud as your breaks ring.")
                    .type(.bodySm).foregroundStyle(AppColor.textMuted)
                TestAlarm(test: model.proof.test, onTest: test)
            }
            .panel()
        }
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { preview.stop() }
        .onChange(of: scenePhase) { _, phase in if phase == .background { preview.stop() } }
    }

    private func choice(_ sound: AlarmSound) -> some View {
        let isChosen = sound == model.alarmSound
        return Button {
            Task { await model.setAlarmSound(sound) }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: Space.sm) {
                RowIcon(name: isChosen ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isChosen ? AppColor.accentInk : AppColor.textMuted)
                VStack(alignment: .leading, spacing: 0) {
                    sound.title.type(.bodyStrong)
                    detail(sound)?.type(.bodySm).foregroundStyle(AppColor.textMuted)
                }
            }
            .frame(maxWidth: .infinity, minHeight: Size.touch, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    private func detail(_ sound: AlarmSound) -> Text? {
        switch sound {
        case .system: Text("The alarm of your iPhone. The app cannot play it here, but you can let it ring below.")
        case .oinkHouse: Text("Pigs oink in time with the beat.")
        default: nil
        }
    }

    private var test: (() -> Void)? {
        model.alarmAccess == .granted
            ? {
                preview.stop()
                Task { await model.testAlarm() }
            } : nil
    }
}

/// Plays a sound once.
@MainActor @Observable
private final class SoundPreview {
    private(set) var playing: URL?
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var end: Task<Void, Never>?

    func play(_ file: URL) {
        stop()
        do {
            // Whoever taps wants to hear it, also in silent mode.
            try AVAudioSession.sharedInstance().setCategory(.playback)
            try AVAudioSession.sharedInstance().setActive(true)
            let player = try AVAudioPlayer(contentsOf: file)
            guard player.play() else { return }
            self.player = player
            playing = file
            end = Task {
                try? await Task.sleep(for: .seconds(player.duration))
                if !Task.isCancelled { stop() }
            }
        } catch { EventLog.add("no preview: \(error)") }
    }

    func stop() {
        guard playing != nil else { return }
        end?.cancel()
        player?.stop()
        player = nil
        playing = nil
        // Music that was on goes on.
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
