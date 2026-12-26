import Storage
import SwiftUI

/// In Settings: the history as a file, and back.
struct HistoryPanel: View {
    let model: AppModel
    @State private var file: HistoryFile?
    @State private var saves = false
    @State private var picks = false
    @State private var note: LocalizedStringResource?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            Text("Your history").type(.titleSm).accessibilityAddTraits(.isHeader)
            Text("It is on this iPhone and in its backup. A copy in a file stays when you delete the app. It also holds your settings and the times you were busy, so keep it where only you can see it.")
                .type(.bodySm).foregroundStyle(AppColor.textMuted)
            AppButton("Save a copy", kind: .secondary, fill: true) {
                note = nil
                file = model.copyOfHistory()
                saves = file != nil
            }
            AppButton("Restore from a copy", kind: .secondary, fill: true) {
                note = nil
                picks = true
            }
            if let note {
                Label { Text(note) } icon: { Image(systemName: "checkmark") }
                    .type(.bodySm).foregroundStyle(AppColor.success)
            }
        }
        .panel()
        .fileExporter(isPresented: $saves, document: file, contentType: .untilupHistory, defaultFilename: HistoryFile.name) { result in
            file = nil
            switch result {
            case .success: say("The copy is saved.")
            case .failure: model.sayCopyFailed()
            }
        }
        .restoresHistory(isPresented: $picks, model: model) { say("Your history is back.") }
    }

    private func say(_ text: LocalizedStringResource) {
        note = text
        AccessibilityNotification.Announcement(String(localized: text)).post()
    }
}

extension View {
    /// Lets the user pick a copy, and asks before it takes the place of a history.
    func restoresHistory(isPresented: Binding<Bool>, model: AppModel, onDone: @escaping () -> Void = {}) -> some View {
        modifier(RestoresHistory(isPresented: isPresented, model: model, onDone: onDone))
    }
}

private struct RestoresHistory: ViewModifier {
    @Binding var isPresented: Bool
    let model: AppModel
    let onDone: () -> Void
    @State private var copy: HistoryCopy?
    @State private var asks = false

    func body(content: Content) -> some View {
        content
            .fileImporter(isPresented: $isPresented, allowedContentTypes: [.untilupHistory]) { result in
                guard case .success(let url) = result else { return }
                Task {
                    guard let copy = await model.readCopy(url) else { return }
                    // Nothing is here yet that could be lost.
                    if model.schedule == nil { return await putBack(copy) }
                    self.copy = copy
                    asks = true
                }
            }
            .alert("Replace your history?", isPresented: $asks, presenting: copy) { copy in
                Button("Replace", role: .destructive) { Task { await putBack(copy) } }
                Button("Cancel", role: .cancel) {}
            } message: { copy in
                Text("Breaks done: \(copy.breaksDone) in the copy, \(model.breaksDone()) on this iPhone. What is here now will be gone, and your settings will be those of the copy.")
            }
    }

    private func putBack(_ copy: HistoryCopy) async {
        if await model.putBack(copy) { onDone() }
    }
}
