import SwiftUI

private struct Chip: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(verbatim: title)
                .type(.bodyStrong, control: true)
                .foregroundStyle(selected ? AppColor.onAccent : AppColor.text)
                .padding(.horizontal, Space.sm)
                .padding(.vertical, Space.xs)
                .frame(minWidth: Size.touch, minHeight: Size.touch)
                .background(selected ? AppColor.accent : AppColor.bg, in: .rect(cornerRadius: Size.touch / 2))
                .overlay {
                    RoundedRectangle(cornerRadius: Size.touch / 2)
                        .strokeBorder(selected ? AppColor.accentInk : AppColor.borderInput, lineWidth: Stroke.thin)
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Multi select: work days. Selection is the `work_days` bit mask, bit 0 = Monday.
struct DayToggles: View {
    /// Monday first.
    let names: [String]
    @Binding var mask: Int

    var body: some View {
        FlowLayout {
            ForEach(names.indices, id: \.self) { i in
                Chip(title: names[i], selected: mask & (1 << i) != 0) { mask ^= 1 << i }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Work days")
    }
}

/// Multi select, in the order of the options.
struct ToggleChips<Value: Hashable>: View {
    let label: LocalizedStringKey
    let options: [Value]
    @Binding var selection: Set<Value>
    let title: (Value) -> String

    var body: some View {
        FlowLayout {
            ForEach(options, id: \.self) { option in
                Chip(title: title(option), selected: selection.contains(option)) {
                    selection.formSymmetricDifference([option])
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(label))
    }
}

/// Single select: interval, mission and reps.
struct ChoiceChips<Value: Hashable>: View {
    let label: LocalizedStringKey
    let options: [Value]
    @Binding var selection: Value
    let title: (Value) -> String

    var body: some View {
        FlowLayout {
            ForEach(options, id: \.self) { option in
                Chip(title: title(option), selected: option == selection) { selection = option }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(label))
    }
}

/// The system time picker in a bordered field. The value is a minute of the day.
struct TimeField: View {
    let label: LocalizedStringKey
    @Binding var minute: Int
    var error: LocalizedStringKey?
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            DatePicker(selection: date, displayedComponents: .hourAndMinute) {
                Text(label).type(.body)
            }
            // The system picker keeps its old height when the text size gets smaller.
            .id(textSize)
            // A plain clock time: no zone and no daylight saving.
            .environment(\.timeZone, .gmt)
            .padding(.horizontal, Space.md)
            .padding(.vertical, Space.xs)
            .frame(minHeight: Size.button)
            .overlay {
                RoundedRectangle(cornerRadius: Radius.md)
                    .strokeBorder(error == nil ? AppColor.borderInput : AppColor.danger, lineWidth: Stroke.thin)
            }
            if let error {
                Text(error).type(.bodySm).foregroundStyle(AppColor.danger)
            }
        }
    }

    private var date: Binding<Date> {
        Binding(
            get: { Date(timeIntervalSinceReferenceDate: Double(minute * 60)) },
            set: { minute = Int($0.timeIntervalSinceReferenceDate / 60) % 1440 })
    }
}
