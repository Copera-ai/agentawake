import AppKit
import SwiftUI

/// The first menu row: a title, a line saying what the Mac does now, and the switch.
struct SwitchRow: View {
    var isOn = false
    var isEnabled = true
    var detail = ""
    /// Every text `detail` can show. The row is always as wide as the longest one, so the
    /// switch stays put when the text changes.
    var allDetails: [String] = []
    /// Lines the title up with the other items, which shift when one has a checkmark.
    var isIndented = false
    var onToggle: @MainActor (Bool) -> Void = { _ in }

    var body: some View {
        Toggle(isOn: Binding(get: { isOn }, set: { onToggle($0) })) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Keep awake").font(.system(size: NSFont.systemFontSize, weight: .semibold))
                ZStack(alignment: .leading) {
                    ForEach(allDetails, id: \.self) { Text($0).hidden() }
                    Text(detail).foregroundStyle(.secondary)
                }
                .font(.system(size: NSFont.smallSystemFontSize))
            }
        }
        .toggleStyle(MenuSwitchStyle())
        // Not `disabled`: it would dim the row for the instant a change takes.
        .allowsHitTesting(isEnabled)
        .padding(.leading, isIndented ? 30 : 16)
        .padding(.trailing, 16)
        .padding(.vertical, 6)
        .frame(minWidth: 280)
        .fixedSize()
    }
}

/// A menu never becomes the active window, so the system switch draws its "on" state in
/// gray there. This one keeps its color; the whole row is clickable.
private struct MenuSwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 12) {
                configuration.label
                Spacer(minLength: 0)
                Capsule()
                    .fill(configuration.isOn ? AnyShapeStyle(Color.green) : AnyShapeStyle(.tertiary))
                    .frame(width: 36, height: 20)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                        Circle().fill(.white).padding(2).shadow(radius: 0.5)
                    }
                    .animation(.snappy(duration: 0.15), value: configuration.isOn)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
