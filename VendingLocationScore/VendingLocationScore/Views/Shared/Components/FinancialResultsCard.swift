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

    private var isProfit: Bool { results.netProfitMonthly >= 0 }

    var body: some View {
        VStack(spacing: 12) {
            // ── Hero: Net Profit ──────────────────────────────────────
            heroProfitCard

            // ── Secondary metrics grid ────────────────────────────────
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ResultTile(
                    icon: "cart.fill",
                    title: "Daily Transactions",
                    value: String(format: "%.1f", results.expectedTransactionsPerDay),
                    unit: "/ day",
                    color: .blue
                )
                ResultTile(
                    icon: "arrow.up.right.circle.fill",
                    title: "Gross Revenue",
                    value: formatCurrency(results.grossRevenueMonthly),
                    unit: "monthly",
                    color: .green
                )
                ResultTile(
                    icon: "shippingbox.fill",
                    title: "Product Costs",
                    value: formatCurrency(results.productCostsMonthly),
                    unit: "monthly",
                    color: .orange
                )
                ResultTile(
                    icon: "car.fill",
                    title: "Route Costs",
                    value: formatCurrency(results.routeCostsMonthly),
                    unit: "monthly",
                    color: .purple
                )
            }

            // ── Supplementary row ─────────────────────────────────────
            HStack(spacing: 0) {
                SupplementaryRow(label: "Commission", value: formatCurrency(results.commissionMonthly))

                if let paybackMonths = results.paybackMonths, paybackMonths > 0 {
                    Divider()
                        .frame(height: 28)
                        .padding(.horizontal, 12)
                    SupplementaryRow(
                        label: "Payback Period",
                        value: String(format: "%.1f mo", paybackMonths)
                    )
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(.systemGray6))
            )
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.systemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color(.systemGray5).opacity(0.5), lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
    }

    // MARK: - Hero Card

    private var heroProfitCard: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: isProfit ? "chart.line.uptrend.xyaxis" : "chart.line.downtrend.xyaxis")
                    .font(.caption)
                    .fontWeight(.semibold)
                Text("Monthly Net Profit")
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }
            .foregroundColor(.white.opacity(0.85))

            Text(formatCurrency(results.netProfitMonthly))
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            HStack(spacing: 8) {
                HStack(spacing: 3) {
                    Image(systemName: "percent")
                        .font(.caption2)
                    Text(String(format: "%.1f%% margin", results.perVendMarginPct * 100))
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .foregroundColor(.white.opacity(0.8))

                Text("·")
                    .foregroundColor(.white.opacity(0.4))

                HStack(spacing: 3) {
                    Image(systemName: "target")
                        .font(.caption2)
                    Text(String(format: "%.1f tx/day breakeven", results.breakevenTxDay))
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .foregroundColor(.white.opacity(0.8))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .padding(.horizontal, 20)
        .background(heroGradient)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var heroGradient: some View {
        Group {
            if isProfit {
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 0.15, green: 0.72, blue: 0.45),
                        Color(red: 0.08, green: 0.55, blue: 0.65)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            } else {
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 0.85, green: 0.25, blue: 0.25),
                        Color(red: 0.70, green: 0.15, blue: 0.45)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
    }

    // MARK: - Helpers

    private func formatCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.maximumFractionDigits = 0
        formatter.minimumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "$\(Int(value))"
    }
}

// MARK: - Result Tile

private struct ResultTile: View {
    let icon: String
    let title: String
    let value: String
    let unit: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundColor(color)
                Text(title)
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.2)
                    .lineLimit(1)
            }

            Text(value)
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(unit)
                .font(.caption2)
                .foregroundColor(Color(.tertiaryLabel))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(color.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(color.opacity(0.18), lineWidth: 1)
        )
    }
}

// MARK: - Supplementary Row

private struct SupplementaryRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Preview
#if DEBUG
#Preview("FinancialResultsCard") {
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

    ScrollView {
        FinancialResultsCard(results: sampleResults)
            .padding()
    }
    .background(Color(.systemGroupedBackground))
}
#endif
