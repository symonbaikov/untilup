import SwiftUI

extension Color {
    init(light: Int, dark: Int) {
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(rgb: dark) : UIColor(rgb: light) })
    }
}

extension UIColor {
    fileprivate convenience init(rgb: Int) {
        self.init(
            red: CGFloat(rgb >> 16 & 0xFF) / 255, green: CGFloat(rgb >> 8 & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255, alpha: 1)
    }
}

struct TypeToken: Sendable {
    let size: CGFloat
    let line: CGFloat
    let weight: Int
    /// The system style whose Dynamic Type curve this follows.
    let scale: Font.TextStyle

    /// Button labels and card headings.
    static let bodyStrong = TypeToken(size: body.size, line: body.line, weight: 700, scale: body.scale)
    static let bodySmStrong = TypeToken(size: bodySm.size, line: bodySm.line, weight: 700, scale: bodySm.scale)

    /// The bundled file is one variable font; each weight is a named instance of it.
    fileprivate func font(bold: Bool) -> Font {
        let name =
            switch bold ? weight + 200 : weight {
            case ..<600: "Manrope-Medium"
            case ..<700: "Manrope-SemiBold"
            case ..<800: "Manrope-Bold"
            default: "Manrope-ExtraBold"
            }
        return .custom(name, size: size, relativeTo: scale)
    }
}

private struct TypeStyle: ViewModifier {
    let token: TypeToken
    let control: Bool
    @Environment(\.legibilityWeight) private var legibility

    func body(content: Content) -> some View {
        content
            .font(token.font(bold: legibility == .bold))
            .lineHeight(control ? nil : .multiple(factor: token.line / token.size))
    }
}

extension View {
    /// `control`: for labels on one line, such as buttons, chips and counters. The token's line height puts its extra space
    /// under the text, which pushes a centred label up at large text sizes.
    func type(_ token: TypeToken, control: Bool = false) -> some View {
        modifier(TypeStyle(token: token, control: control))
    }

    /// Page background and default text, for the root of every screen.
    func screenStyle() -> some View {
        type(.body)
            .foregroundStyle(AppColor.text)
            .tint(AppColor.accentInk)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppColor.bg)
    }

    func panel(_ fill: Color = AppColor.surface, radius: CGFloat = Radius.lg) -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.md)
            .background(fill, in: .rect(cornerRadius: radius))
    }
}
