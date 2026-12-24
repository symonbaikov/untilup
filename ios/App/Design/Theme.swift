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

/// A scrolling page with our margins. The title is the page's heading.
struct Page<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.md) {
                Text(title).type(.title).accessibilityAddTraits(.isHeader)
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.lg)
        }
        .scrollBounceBehavior(.basedOnSize)
        #if DEBUG
        .defaultScrollAnchor(Demo.scrollAnchor)
        #endif
        .screenStyle()
    }
}

/// A decorative symbol in a fixed-width column, so text beside it lines up.
struct RowIcon: View {
    let name: String
    @ScaledMetric(relativeTo: .body) private var width = Size.icon

    var body: some View {
        Image(systemName: name).frame(width: width).accessibilityHidden(true)
    }
}

/// Puts items in rows and starts a new row when one is full.
struct FlowLayout: Layout {
    var spacing = Space.xs

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        place(subviews, width: proposal.width ?? .infinity).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, frame) in zip(subviews, place(subviews, width: bounds.width).frames) {
            view.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size))
        }
    }

    private func place(_ subviews: Subviews, width: CGFloat) -> (frames: [CGRect], size: CGSize) {
        var frames: [CGRect] = []
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(ProposedViewSize(width: width.isFinite ? width : nil, height: nil))
            if x > 0, x + size.width > width {
                x = 0
                y += row + spacing
                row = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            x += size.width + spacing
            row = max(row, size.height)
            widest = max(widest, x - spacing)
        }
        return (frames, CGSize(width: widest, height: y + row))
    }
}
