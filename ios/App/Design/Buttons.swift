import SwiftUI

enum ButtonKind { case primary, secondary, text, danger, onCamera }

/// Heights are minimums, so labels survive any text size.
struct AppButton: View {
    let title: LocalizedStringKey
    var kind = ButtonKind.primary
    var fill = false
    var loading = false
    let action: () -> Void

    init(
        _ title: LocalizedStringKey, kind: ButtonKind = .primary, fill: Bool = false,
        loading: Bool = false, action: @escaping () -> Void
    ) {
        self.title = title
        self.kind = kind
        self.fill = fill
        self.loading = loading
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            // The hidden label keeps the button the same size while loading.
            Text(title).opacity(loading ? 0 : 1).overlay { if loading { ProgressView() } }
        }
        .buttonStyle(AppButtonStyle(kind: kind, fill: fill))
        .disabled(loading)
        .accessibilityLabel(Text(title))
        .accessibilityValue(loading ? Text("Loading") : Text(verbatim: ""))
    }
}

struct AppButtonStyle: ButtonStyle {
    var kind = ButtonKind.primary
    var fill = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .type(.bodyStrong, control: true)
            .multilineTextAlignment(.center)
            .foregroundStyle(isEnabled ? foreground : AppColor.text.opacity(0.38))
            .tint(isEnabled ? foreground : AppColor.text.opacity(0.38))
            .padding(.horizontal, Space.lg)
            .padding(.vertical, Space.sm)
            .frame(maxWidth: fill ? .infinity : nil, minHeight: kind == .text ? Size.touch : Size.button)
            .background(isEnabled ? background : disabledBackground, in: shape)
            .overlay { if kind == .secondary { shape.strokeBorder(AppColor.borderInput, lineWidth: Stroke.thin) } }
            .contentShape(shape)
            .opacity(configuration.isPressed ? 0.75 : 1)
            .animation(.easeOut(duration: Motion.fast), value: configuration.isPressed)
    }

    /// A capsule for one line; a tall wrapped label gets the card corner instead.
    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Size.button / 2) }

    private var foreground: Color {
        switch kind {
        case .primary: AppColor.onAccent
        case .danger: AppColor.onDanger
        case .secondary, .text: AppColor.text
        case .onCamera: CameraColor.text
        }
    }

    private var background: Color {
        switch kind {
        case .primary: AppColor.accent
        case .danger: AppColor.danger
        case .secondary, .text: .clear
        case .onCamera: CameraColor.scrim.opacity(CameraColor.scrimAlpha)
        }
    }

    private var disabledBackground: Color {
        kind == .secondary || kind == .text ? .clear : AppColor.text.opacity(0.12)
    }
}
