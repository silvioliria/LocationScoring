import SwiftUI
import SwiftData

struct ResidentialMetricsView: View {
    let location: Location
    let onDataChanged: () -> Void
    @Environment(\.modelContext) private var context

    @State private var selectedMetric: ResidentialMetricType?

    private let accentColor: Color = .purple

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.purple.opacity(0.05), Color.indigo.opacity(0.02)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                LazyVStack(spacing: 20) {
                    // Property Metrics Section
                    CardContainer(accentColor: accentColor) {
                        VStack(alignment: .leading, spacing: 14) {
                            ResidentialSectionHeader(
                                title: "Property Metrics",
                                icon: "building.columns",
                                color: accentColor,
                                score: sectionScore(for: [.unitCount, .occupancyRate, .demographics])
                            )

                            LazyVStack(spacing: 10) {
                                ResidentialInlineMetricRow(
                                    title: "Unit Count",
                                    icon: "building.2",
                                    rating: getMetricRating(for: .unitCount),
                                    notes: getMetricNotes(for: .unitCount),
                                    accentColor: accentColor,
                                    metricType: .unitCount,
                                    onRatingChanged: { saveRating(for: .unitCount, rating: $0) },
                                    onEditNotes: { selectedMetric = .unitCount }
                                )

                                ResidentialInlineMetricRow(
                                    title: "Occupancy Rate",
                                    icon: "person.3",
                                    rating: getMetricRating(for: .occupancyRate),
                                    notes: getMetricNotes(for: .occupancyRate),
                                    accentColor: accentColor,
                                    metricType: .occupancyRate,
                                    onRatingChanged: { saveRating(for: .occupancyRate, rating: $0) },
                                    onEditNotes: { selectedMetric = .occupancyRate }
                                )

                                ResidentialInlineMetricRow(
                                    title: "Demographics",
                                    icon: "person.2",
                                    rating: getMetricRating(for: .demographics),
                                    notes: getMetricNotes(for: .demographics),
                                    accentColor: accentColor,
                                    metricType: .demographics,
                                    onRatingChanged: { saveRating(for: .demographics, rating: $0) },
                                    onEditNotes: { selectedMetric = .demographics }
                                )
                            }
                        }
                    }

                    // Service & Access Section
                    CardContainer(accentColor: accentColor) {
                        VStack(alignment: .leading, spacing: 14) {
                            ResidentialSectionHeader(
                                title: "Service & Access",
                                icon: "door.right.hand.open",
                                color: accentColor,
                                score: sectionScore(for: [.foodService, .vendingRestrictions, .hoursOfOperation, .buildingLayout])
                            )

                            LazyVStack(spacing: 10) {
                                ResidentialInlineMetricRow(
                                    title: "Food Service",
                                    icon: "fork.knife",
                                    rating: getMetricRating(for: .foodService),
                                    notes: getMetricNotes(for: .foodService),
                                    accentColor: accentColor,
                                    metricType: .foodService,
                                    onRatingChanged: { saveRating(for: .foodService, rating: $0) },
                                    onEditNotes: { selectedMetric = .foodService }
                                )

                                ResidentialInlineMetricRow(
                                    title: "Vending Restrictions",
                                    icon: "exclamationmark.triangle",
                                    rating: getMetricRating(for: .vendingRestrictions),
                                    notes: getMetricNotes(for: .vendingRestrictions),
                                    accentColor: accentColor,
                                    metricType: .vendingRestrictions,
                                    onRatingChanged: { saveRating(for: .vendingRestrictions, rating: $0) },
                                    onEditNotes: { selectedMetric = .vendingRestrictions }
                                )

                                ResidentialInlineMetricRow(
                                    title: "Hours of Operation",
                                    icon: "clock",
                                    rating: getMetricRating(for: .hoursOfOperation),
                                    notes: getMetricNotes(for: .hoursOfOperation),
                                    accentColor: accentColor,
                                    metricType: .hoursOfOperation,
                                    onRatingChanged: { saveRating(for: .hoursOfOperation, rating: $0) },
                                    onEditNotes: { selectedMetric = .hoursOfOperation }
                                )

                                ResidentialInlineMetricRow(
                                    title: "Building Layout",
                                    icon: "square.grid.3x3",
                                    rating: getMetricRating(for: .buildingLayout),
                                    notes: getMetricNotes(for: .buildingLayout),
                                    accentColor: accentColor,
                                    metricType: .buildingLayout,
                                    onRatingChanged: { saveRating(for: .buildingLayout, rating: $0) },
                                    onEditNotes: { selectedMetric = .buildingLayout }
                                )
                            }
                        }
                    }

                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedMetric) { metricType in
            ModuleMetricDetailView(
                location: location,
                metricType: metricType,
                onDataChanged: onDataChanged
            )
        }
    }

    // MARK: - Helpers

    private func sectionScore(for metrics: [ResidentialMetricType]) -> Double {
        let ratings = metrics.map { getMetricRating(for: $0) }.filter { $0 > 0 }
        guard !ratings.isEmpty else { return 0.0 }
        return Double(ratings.reduce(0, +)) / Double(ratings.count)
    }

    private func saveRating(for metric: ResidentialMetricType, rating: Int) {
        guard let residentialMetrics = location.residentialMetrics else { return }
        residentialMetrics.updateMetric(metricType: metric, rating: rating, notes: getMetricNotes(for: metric))
        try? context.save()
        onDataChanged()
    }

    private func getMetricRating(for metric: ResidentialMetricType) -> Int {
        guard let m = location.residentialMetrics else { return 0 }
        switch metric {
        case .unitCount: return m.unitCountRating
        case .occupancyRate: return m.occupancyRateRating
        case .demographics: return m.demographicRating
        case .foodService: return m.foodServiceRating
        case .vendingRestrictions: return m.vendingRestrictionsRating
        case .hoursOfOperation: return m.hoursOfOperationRating
        case .buildingLayout: return m.buildingLayoutRating
        }
    }

    private func getMetricNotes(for metric: ResidentialMetricType) -> String {
        guard let m = location.residentialMetrics else { return "" }
        switch metric {
        case .unitCount: return m.unitCountNotes
        case .occupancyRate: return m.occupancyRateNotes
        case .demographics: return m.demographicNotes
        case .foodService: return m.foodServiceNotes
        case .vendingRestrictions: return m.vendingRestrictionsNotes
        case .hoursOfOperation: return m.hoursOfOperationNotes
        case .buildingLayout: return m.buildingLayoutNotes
        }
    }
}

// MARK: - Section Header (mirrors CategoryHeader in CentralizedMetricsView)

private struct ResidentialSectionHeader: View {
    let title: String
    let icon: String
    let color: Color
    let score: Double

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                LinearGradient(
                    gradient: Gradient(colors: [color, color.opacity(0.72)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .frame(width: 34, height: 34)

                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)

                if score > 0 {
                    Text(String(format: "%.1f/5.0", score))
                        .font(.subheadline)
                        .foregroundColor(color)
                } else {
                    Text("Not rated")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            if score > 0 {
                ReusableGaugeView(
                    score: score,
                    maxScore: 5.0,
                    size: .xsmall,
                    showBackground: false,
                    animate: false
                )
            }
        }
    }
}

// MARK: - Inline Metric Row (mirrors MetricRowCard in CentralizedMetricsView)

private struct ResidentialInlineMetricRow: View {
    let title: String
    let icon: String
    let rating: Int
    let notes: String
    let accentColor: Color
    let metricType: ResidentialMetricType
    let onRatingChanged: (Int) -> Void
    let onEditNotes: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: icon)
                        .foregroundColor(accentColor)
                        .font(.system(size: 14, weight: .medium))
                        .frame(width: 20, height: 20)

                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                }

                HStack(spacing: 6) {
                    ForEach(1...5, id: \.self) { star in
                        Button {
                            withAnimation(.spring(response: 0.2, dampingFraction: 0.7)) {
                                onRatingChanged(star)
                            }
                        } label: {
                            Image(systemName: star <= rating ? "star.fill" : "star")
                                .foregroundColor(star <= rating ? accentColor : Color(.systemGray4))
                                .font(.system(size: 22))
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }

                if !notes.isEmpty {
                    Text(notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                } else {
                    Text(rating > 0 ? metricType.starDescription(for: rating) : "Tap a star to rate")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            Button(action: onEditNotes) {
                Image(systemName: "square.and.pencil")
                    .foregroundColor(.secondary)
                    .font(.system(size: 16))
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

}

// MARK: - Preview

struct ResidentialMetricsView_Previews: PreviewProvider {
    static var previews: some View {
        let locationType = LocationType(type: .residential)
        let location = Location(name: "Sample Residential", address: "123 Home St", comment: "Test residential location", locationType: locationType)

        return ResidentialMetricsView(location: location, onDataChanged: {})
    }
}
