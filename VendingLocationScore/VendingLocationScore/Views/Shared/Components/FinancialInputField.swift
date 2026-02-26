import SwiftUI

struct FinancialInputField: View {
    let title: String
    let placeholder: String
    let value: Binding<Double>
    let format: FinancialInputFormat
    let notes: String?

    @FocusState private var isFocused: Bool

    enum FinancialInputFormat {
        case currency
        case percentage
        case number
        case integer
    }

    init(
        title: String,
        placeholder: String,
        value: Binding<Double>,
        format: FinancialInputFormat = .currency,
        notes: String? = nil
    ) {
        self.title = title
        self.placeholder = placeholder
        self.value = value
        self.format = format
        self.notes = notes
    }

    private var percentageValue: Binding<Double> {
        Binding(
            get: { format == .percentage ? value.wrappedValue * 100.0 : value.wrappedValue },
            set: { newValue in
                value.wrappedValue = format == .percentage ? newValue / 100.0 : newValue
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
                .textCase(.uppercase)
                .tracking(0.3)

            HStack(spacing: 3) {
                if format == .currency {
                    Text("$")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(isFocused ? .accentColor : Color(.tertiaryLabel))
                }

                TextField(placeholder, value: percentageValue, format: inputFormat)
                    .keyboardType(keyboardType)
                    .textFieldStyle(.plain)
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                    .focused($isFocused)

                if format == .percentage {
                    Text("%")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(isFocused ? .accentColor : Color(.tertiaryLabel))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(.systemGray6))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(isFocused ? Color.accentColor : Color.clear, lineWidth: 1.5)
            )
            .animation(.easeInOut(duration: 0.18), value: isFocused)

            if let notes = notes, !notes.isEmpty {
                Text(notes)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 2)
            }
        }
    }

    private var inputFormat: FloatingPointFormatStyle<Double> {
        switch format {
        case .currency:
            return .number.precision(.fractionLength(2))
        case .percentage:
            return .number.precision(.fractionLength(4))
        case .number:
            return .number.precision(.fractionLength(2))
        case .integer:
            return .number.precision(.fractionLength(0))
        }
    }

    private var keyboardType: UIKeyboardType {
        switch format {
        case .currency, .number, .percentage:
            return .decimalPad
        case .integer:
            return .numberPad
        }
    }
}

// MARK: - Integer Input Field
struct FinancialIntegerInputField: View {
    let title: String
    let placeholder: String
    let value: Binding<Int>
    let notes: String?

    @FocusState private var isFocused: Bool

    init(
        title: String,
        placeholder: String,
        value: Binding<Int>,
        notes: String? = nil
    ) {
        self.title = title
        self.placeholder = placeholder
        self.value = value
        self.notes = notes
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
                .textCase(.uppercase)
                .tracking(0.3)

            TextField(placeholder, value: value, format: .number)
                .keyboardType(.numberPad)
                .textFieldStyle(.plain)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
                .focused($isFocused)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color(.systemGray6))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(isFocused ? Color.accentColor : Color.clear, lineWidth: 1.5)
                )
                .animation(.easeInOut(duration: 0.18), value: isFocused)

            if let notes = notes, !notes.isEmpty {
                Text(notes)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 2)
            }
        }
    }
}

// MARK: - Preview
#if DEBUG
#Preview("FinancialInputField") {
    @Previewable @State var currencyValue: Double = 2.50
    @Previewable @State var percentageValue: Double = 0.15
    @Previewable @State var integerValue: Int = 30

    VStack(spacing: 16) {
        FinancialInputField(
            title: "Average Ticket",
            placeholder: "2.50",
            value: $currencyValue,
            format: .currency
        )
        FinancialInputField(
            title: "Commission Rate",
            placeholder: "15.00",
            value: $percentageValue,
            format: .percentage
        )
        FinancialIntegerInputField(
            title: "Days per Month",
            placeholder: "30",
            value: $integerValue
        )
    }
    .padding()
    .background(Color(.systemBackground))
}
#endif
