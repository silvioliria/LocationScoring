import SwiftUI

struct FinancialResultsCard: View {
    let results: FinancialResults
    
    struct FinancialResults {
        let expectedTransactionsPerDay: Double
        let grossRevenueMonthly: Double
        let productCostsMonthly: Double
        let routeCostsMonthly: Double
        let commissionMonthly: Double
        let netProfitMonthly: Double
        let perVendMarginPct: Double
        let breakevenTxDay: Double
        let paybackMonths: Double?
    }
    
    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Image(systemName: "chart.bar.xaxis")
                    .foregroundColor(.indigo)
                    .font(.title2)
                
                Text("Calculated Results")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            
            // Results Grid
            VStack(spacing: 12) {
                // Top Row - Key Metrics
                HStack(spacing: 12) {
                    ResultMetricCard(
                        title: "Daily Transactions",
                        value: String(format: "%.1f", results.expectedTransactionsPerDay),
                        subtitle: "transactions/day",
                        color: .blue
                    )
                    
                    ResultMetricCard(
                        title: "Monthly Revenue",
                        value: formatCurrency(results.grossRevenueMonthly),
                        subtitle: "gross revenue",
                        color: .green
                    )
                }
                
                // Middle Row - Costs
                HStack(spacing: 12) {
                    ResultMetricCard(
                        title: "Product Costs",
                        value: formatCurrency(results.productCostsMonthly),
                        subtitle: "monthly",
                        color: .red
                    )
                    
                    ResultMetricCard(
                        title: "Route Costs",
                        value: formatCurrency(results.routeCostsMonthly),
                        subtitle: "monthly",
                        color: .orange
                    )
                }
                
                // Bottom Row - Profit & Margin
                HStack(spacing: 12) {
                    ResultMetricCard(
                        title: "Net Profit",
                        value: formatCurrency(results.netProfitMonthly),
                        subtitle: "monthly",
                        color: results.netProfitMonthly >= 0 ? .green : .red,
                        isHighlighted: true
                    )
                    
                    ResultMetricCard(
                        title: "Per-Vend Margin",
                        value: String(format: "%.1f%%", results.perVendMarginPct * 100),
                        subtitle: "margin",
                        color: results.perVendMarginPct >= 0 ? .green : .red
                    )
                }
                
                // Additional Metrics
                VStack(spacing: 8) {
                    HStack {
                        Text("Break-even Transactions:")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("\(String(format: "%.1f", results.breakevenTxDay)) per day")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)
                    }
                    
                    if let paybackMonths = results.paybackMonths, paybackMonths > 0 {
                        HStack {
                            Text("Payback Period:")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("\(String(format: "%.1f", paybackMonths)) months")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.primary)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(.systemGray6))
                )
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
        )
    }
    
    private func formatCurrency(_ value: Double) -> String {
        return String(format: "$%.2f", value)
    }
}

// MARK: - Result Metric Card
struct ResultMetricCard: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color
    let isHighlighted: Bool
    
    init(
        title: String,
        value: String,
        subtitle: String,
        color: Color,
        isHighlighted: Bool = false
    ) {
        self.title = title
        self.value = value
        self.subtitle = subtitle
        self.color = color
        self.isHighlighted = isHighlighted
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
                .lineLimit(1)
            
            Text(value)
                .font(isHighlighted ? .title3 : .headline)
                .fontWeight(isHighlighted ? .bold : .semibold)
                .foregroundColor(color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            
            Text(subtitle)
                .font(.caption2)
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(isHighlighted ? color.opacity(0.1) : Color(.systemGray6))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(
                            isHighlighted ? color.opacity(0.3) : Color.clear,
                            lineWidth: 1
                        )
                )
        )
    }
}

// MARK: - Preview
struct FinancialResultsCard_Previews: PreviewProvider {
    static var previews: some View {
        let sampleResults = FinancialResultsCard.FinancialResults(
            expectedTransactionsPerDay: 15.5,
            grossRevenueMonthly: 1162.50,
            productCostsMonthly: 465.00,
            routeCostsMonthly: 200.00,
            commissionMonthly: 174.38,
            netProfitMonthly: 323.12,
            perVendMarginPct: 0.28,
            breakevenTxDay: 12.9,
            paybackMonths: 18.5
        )
        
        FinancialResultsCard(results: sampleResults)
            .padding()
            .background(Color(.systemGroupedBackground))
    }
}
