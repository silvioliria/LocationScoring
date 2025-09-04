import SwiftUI

struct FinancialInputField: View {
    let title: String
    let placeholder: String
    let value: Binding<Double>
    let format: FinancialInputFormat
    let notes: String?
    
    @State private var isEditing = false
    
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
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Title
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            // Input Field
            HStack {
                if format == .currency {
                    Text("$")
                        .foregroundColor(.secondary)
                        .font(.body)
                }
                
                TextField(placeholder, value: value, format: inputFormat)
                    .keyboardType(keyboardType)
                    .textFieldStyle(PlainTextFieldStyle())
                    .font(.body)
                    .foregroundColor(.primary)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color(.systemGray6))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(
                                        isEditing ? Color.blue : Color(.systemGray4),
                                        lineWidth: isEditing ? 2 : 1
                                    )
                            )
                    )
                    .onTapGesture {
                        isEditing = true
                    }
                    .onChange(of: value.wrappedValue) {
                        isEditing = true
                    }
                
                if format == .percentage {
                    Text("%")
                        .foregroundColor(.secondary)
                        .font(.body)
                }
            }
            
            // Notes
            if let notes = notes, !notes.isEmpty {
                Text(notes)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 4)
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
        case .currency, .number:
            return .decimalPad
        case .percentage:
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
    
    @State private var isEditing = false
    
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
        VStack(alignment: .leading, spacing: 8) {
            // Title
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            // Input Field
            TextField(placeholder, value: value, format: .number)
                .keyboardType(.numberPad)
                .textFieldStyle(PlainTextFieldStyle())
                .font(.body)
                .foregroundColor(.primary)
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(.systemGray6))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(
                                    isEditing ? Color.blue : Color(.systemGray4),
                                    lineWidth: isEditing ? 2 : 1
                                )
                        )
                )
                .onTapGesture {
                    isEditing = true
                }
                .onChange(of: value.wrappedValue) {
                    isEditing = true
                }
            
            // Notes
            if let notes = notes, !notes.isEmpty {
                Text(notes)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 4)
            }
        }
    }
}

// MARK: - Preview
struct FinancialInputField_Previews: PreviewProvider {
    @State private static var currencyValue: Double = 2.50
    @State private static var percentageValue: Double = 0.15
    @State private static var numberValue: Double = 100.0
    @State private static var integerValue: Int = 30
    
    static var previews: some View {
        VStack(spacing: 20) {
            FinancialInputField(
                title: "Average Ticket",
                placeholder: "2.50",
                value: $currencyValue,
                format: .currency,
                notes: "Expected revenue per transaction"
            )
            
            FinancialInputField(
                title: "Commission Rate",
                placeholder: "0.15",
                value: $percentageValue,
                format: .percentage,
                notes: "Host commission percentage"
            )
            
            FinancialInputField(
                title: "Daily Foot Traffic",
                placeholder: "100",
                value: $numberValue,
                format: .number
            )
            
            FinancialIntegerInputField(
                title: "Days per Month",
                placeholder: "30",
                value: $integerValue,
                notes: "Operating days per month"
            )
        }
        .padding()
        .background(Color(.systemGroupedBackground))
    }
}
