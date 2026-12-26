import SwiftUI

/// What the app uses, and how to check that without believing us. From the welcome and from Settings.
struct PrivacyView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        Page(title: "Privacy") {
            Text("An app with a camera has to earn your trust. This is all it uses, and how you can check.")
            VStack(alignment: .leading, spacing: Space.md) {
                Text("What it uses").type(.titleSm).accessibilityAddTraits(.isHeader)
                row("camera", "Camera", "During a set only. Each picture is looked at once, to find your joints, and then dropped. The microphone is never used.")
                row("figure.walk", "Steps", "During a walk only. Their number is kept.")
                row("calendar", "Calendar", "Only if you switch it on. The times you are busy are kept, but no titles and no names.")
                row("iphone", "Your history", "It stays on this iPhone, and in its backup if you make one.")
                row("network.slash", "No internet", "No account, no ads, no trackers, and no code that sends anything.")
            }
            .panel()
            VStack(alignment: .leading, spacing: Space.md) {
                Text("Check it yourself").type(.titleSm).accessibilityAddTraits(.isHeader)
                row("airplane", "In airplane mode", "Turn it on and do a break. Everything works as before.")
                row("list.bullet.clipboard", "With Apple's report", "In the iPhone's Settings, open Privacy & Security, then App Privacy Report, and turn it on. After a few days, look under App Network Activity: Untilup should not be there. The camera is listed, for your sets.")
                row("curlybraces", "In the code", "All of it is open. Read it, or build the app yourself.")
                AppButton("See the code", kind: .secondary, fill: true) { openURL(SourceCode.url) }
                    .accessibilityAddTraits(.isLink)
                Text("Opens in your browser, in English.").type(.bodySm).foregroundStyle(AppColor.textMuted)
                if let commit = SourceCode.commit {
                    Text("This version was built from commit \(String(commit.prefix(7))).").type(.bodySm).foregroundStyle(AppColor.textMuted)
                }
            }
            .panel()
            Text("Nobody can see from outside that the copy in the App Store was made from exactly this code. But Apple's report shows what the copy on your iPhone really does.")
                .type(.bodySm).foregroundStyle(AppColor.textMuted)
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ icon: String, _ title: LocalizedStringKey, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.sm) {
            RowIcon(name: icon).foregroundStyle(AppColor.accentInk)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).type(.bodyStrong)
                Text(text).type(.bodySm).foregroundStyle(AppColor.textMuted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// The promise on the first screen, and the way to the proof.
struct PrivacyPanel: View {
    var body: some View {
        NavigationLink { PrivacyView() } label: {
            HStack(alignment: .firstTextBaseline, spacing: Space.sm) {
                RowIcon(name: "lock.shield.fill").foregroundStyle(AppColor.success)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text("Nothing leaves this phone").type(.bodyStrong)
                    Text("No account, no ads, no trackers. The camera records nothing.")
                        .type(.bodySm).foregroundStyle(AppColor.textMuted)
                    Text("Check it yourself").type(.bodyStrong).foregroundStyle(AppColor.accentInk)
                }
                .multilineTextAlignment(.leading)
            }
            .panel()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// Where the code of this very build is. tools/release.sh writes the commit into the app.
enum SourceCode {
    static let commit = (Bundle.main.object(forInfoDictionaryKey: "SourceCommit") as? String).flatMap { $0.isEmpty ? nil : $0 }
    static let url = URL(string: "https://github.com/symonbaikov/untilup" + (commit.map { "/tree/\($0)" } ?? ""))!
}
