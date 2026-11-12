import SwiftUI

struct NumberEditPopover: ViewModifier {
  @Binding var isPresented: Bool
  let label: String
  let value: Double
  let range: ClosedRange<Double>
  let decimals: Int
  let unit: String
  let onCommit: (Double) -> Void

  @State private var text: String = ""

  func body(content: Content) -> some View {
    content.popover(isPresented: $isPresented, arrowEdge: .bottom) {
      VStack(alignment: .leading, spacing: 8) {
        Text(label)
          .font(.caption)
          .foregroundStyle(.secondary)
        TextField("", text: $text)
          .textFieldStyle(.roundedBorder)
          .frame(width: 120)
          .onSubmit(commit)
        Text(rangeHint)
          .font(.caption2)
          .foregroundStyle(.secondary)
        HStack {
          Spacer()
          Button("Cancel") { isPresented = false }
            .controlSize(.small)
          Button("OK", action: commit)
            .controlSize(.small)
            .keyboardShortcut(.defaultAction)
            .tint(.viperPurple)
        }
      }
      .padding(12)
      .onAppear { text = format(value) }
    }
  }

  private var rangeHint: String {
    let lo = format(range.lowerBound)
    let hi = format(range.upperBound)
    return unit.isEmpty ? "Range: \(lo) – \(hi)" : "Range: \(lo) – \(hi) \(unit)"
  }

  private func format(_ v: Double) -> String {
    decimals <= 0 ? String(Int(v.rounded())) : String(format: "%.\(decimals)f", v)
  }

  private func commit() {
    if let parsed = Double(text.trimmingCharacters(in: .whitespaces)) {
      let clamped = min(range.upperBound, max(range.lowerBound, parsed))
      onCommit(clamped)
    }
    isPresented = false
  }
}

struct EditableValue<Label: View>: View {
  let editLabel: String
  let value: Double
  let range: ClosedRange<Double>
  let decimals: Int
  let unit: String
  let onCommit: (Double) -> Void
  @ViewBuilder let content: () -> Label

  @State private var editing = false

  var body: some View {
    content()
      .contentShape(Rectangle())
      .onTapGesture { editing = true }
      .numberEditPopover(
        isPresented: $editing, label: editLabel, value: value,
        range: range, decimals: decimals, unit: unit, onCommit: onCommit
      )
  }
}

extension View {
  func numberEditPopover(
    isPresented: Binding<Bool>,
    label: String,
    value: Double,
    range: ClosedRange<Double>,
    decimals: Int,
    unit: String,
    onCommit: @escaping (Double) -> Void
  ) -> some View {
    modifier(
      NumberEditPopover(
        isPresented: isPresented,
        label: unit.isEmpty ? label : "\(label) (\(unit))",
        value: value,
        range: range,
        decimals: decimals,
        unit: unit,
        onCommit: onCommit
      )
    )
  }
}
