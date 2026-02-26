import SwiftUI
import SwiftData

struct IndustrialMetricsView: View {
    let location: Location
    let onDataChanged: () -> Void
    @Environment(\.modelContext) private var context
    @State private var selectedMetric: IndustrialMetricType?

    var body: some View {
        VStack(spacing: 0) {
            // Sticky Score Widget at the top
            CompactIndustrialScoreWidget(location: location)
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 5)

            // Visual separator
            Divider()
                .padding(.horizontal, 20)

            // Scrollable Metrics Sections
            ScrollView {
                VStack(spacing: 20) {
                    Color.clear.frame(height: 10)

                    // Workforce Section
                    MetricsSectionCard(
                        title: "Workforce",
                        icon: "person.3.fill",
                        iconColor: .gray,
                        content: {
                            VStack(spacing: 12) {
                                IndustrialMetricRowView(
                                    title: IndustrialMetricType.shiftWorkerAccess.title,
                                    rating: getMetricRating(for: .shiftWorkerAccess),
                                    notes: getMetricNotes(for: .shiftWorkerAccess),
                                    onTap: { selectedMetric = .shiftWorkerAccess }
                                )
                                IndustrialMetricRowView(
                                    title: IndustrialMetricType.employeeCount.title,
                                    rating: getMetricRating(for: .employeeCount),
                                    notes: getMetricNotes(for: .employeeCount),
                                    onTap: { selectedMetric = .employeeCount }
                                )
                            }
                        }
                    )

                    // Facility Section
                    MetricsSectionCard(
                        title: "Facility",
                        icon: "gearshape.2",
                        iconColor: .gray,
                        content: {
                            VStack(spacing: 12) {
                                IndustrialMetricRowView(
                                    title: IndustrialMetricType.warehouseSize.title,
                                    rating: getMetricRating(for: .warehouseSize),
                                    notes: getMetricNotes(for: .warehouseSize),
                                    onTap: { selectedMetric = .warehouseSize }
                                )
                                IndustrialMetricRowView(
                                    title: IndustrialMetricType.breakRoomAccess.title,
                                    rating: getMetricRating(for: .breakRoomAccess),
                                    notes: getMetricNotes(for: .breakRoomAccess),
                                    onTap: { selectedMetric = .breakRoomAccess }
                                )
                                IndustrialMetricRowView(
                                    title: IndustrialMetricType.safetyRestrictions.title,
                                    rating: getMetricRating(for: .safetyRestrictions),
                                    notes: getMetricNotes(for: .safetyRestrictions),
                                    onTap: { selectedMetric = .safetyRestrictions }
                                )
                            }
                        }
                    )
                }
                .padding(.horizontal)
                .padding(.top, 16)
                .padding(.bottom, 32)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedMetric) { metricType in
            ModuleMetricDetailView(
                location: location,
                metricType: metricType,
                onDataChanged: onDataChanged
            )
        }
    }

    private func getMetricRating(for metric: IndustrialMetricType) -> Int {
        if let metrics = location.industrialMetrics {
            return metrics.getMetric(metricType: metric).rating
        }
        return 0
    }

    private func getMetricNotes(for metric: IndustrialMetricType) -> String {
        if let metrics = location.industrialMetrics {
            return metrics.getMetric(metricType: metric).notes
        }
        return ""
    }
}

// MARK: - Industrial Metric Row View

struct IndustrialMetricRowView: View {
    let title: String
    let rating: Int
    let notes: String
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                Image(systemName: getIconForMetric(title))
                    .foregroundColor(.blue)
                    .font(.system(size: 16, weight: .medium))
                    .frame(width: 24, height: 24)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.primary)

                    if rating == 0 {
                        Text("Not Rated")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        HStack(spacing: 2) {
                            ForEach(1...5, id: \.self) { star in
                                Image(systemName: star <= rating ? "star.fill" : "star")
                                    .foregroundColor(star <= rating ? .yellow : Color(.systemGray4))
                                    .font(.system(size: 12))
                            }
                        }
                    }

                    if !notes.isEmpty {
                        Text(notes)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
                    .font(.system(size: 12, weight: .medium))
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.secondarySystemBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color(.separator), lineWidth: 0.5)
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func getIconForMetric(_ title: String) -> String {
        switch title {
        case "Shift Worker Access": return "clock.arrow.2.circlepath"
        case "Warehouse Size":      return "building.2"
        case "Employee Count":      return "person.3"
        case "Break Room Access":   return "cup.and.saucer"
        case "Safety Restrictions": return "exclamationmark.shield"
        default:                    return "star"
        }
    }
}

// MARK: - Compact Industrial Score Widget

struct CompactIndustrialScoreWidget: View {
    let location: Location

    private var overallScore: Double {
        location.getIndustrialMetrics()?.calculateOverallScore() ?? 0.0
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("Metrics Score")
                    .font(.headline)
                    .fontWeight(.semibold)

                if overallScore > 0 {
                    Text("Based on rated metrics")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    Text("Rate at least 3 metrics")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            ReusableGaugeView(
                score: overallScore,
                maxScore: 5.0,
                size: .small,
                showBackground: true,
                animate: true
            )
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color(.separator), lineWidth: 0.5)
                )
        )
    }
}

struct IndustrialMetricsView_Previews: PreviewProvider {
    static var previews: some View {
        if let (container, location) = makePreviewData() {
            IndustrialMetricsView(location: location, onDataChanged: {})
                .modelContainer(container)
                .environmentObject(SharedModelContext.shared)
        } else {
            Text("Preview unavailable")
        }
    }

    private static func makePreviewData() -> (ModelContainer, Location)? {
        guard let container = PreviewModelContainer.make() else { return nil }
        let context = container.mainContext
        let locationType = LocationType(type: .industrial)
        let location = Location(name: "Sample Industrial", address: "500 Warehouse Blvd", comment: "Test industrial location", locationType: locationType)
        location.generalMetrics = GeneralMetrics()
        location.financials = Financials()
        location.scorecard = Scorecard()
        location.industrialMetrics = IndustrialMetrics(locationType: .industrial)
        context.insert(location)
        return (container, location)
    }
}
