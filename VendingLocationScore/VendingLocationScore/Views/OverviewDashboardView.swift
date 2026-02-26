import SwiftUI
import SwiftData

// MARK: - Shareable Item (for export sheet)

private struct ShareableItem: Identifiable {
    let id = UUID()
    let url: URL
}

// MARK: - Dashboard View (merged Overview + Dashboard)

struct DashboardView: View {
    let location: Location
    @Binding var selectedTab: Int
    var onDuplicate: (() -> Void)?
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var shareItem: ShareableItem?
    @State private var isDuplicating = false
    @State private var duplicateError: String?

    var body: some View {
        ScrollView {
            LazyVStack(spacing: horizontalSizeClass == .compact ? 20 : 28) {
                LocationInfoCard(location: location)
                PerformanceOverviewCard(location: location)
                ScoresCard(location: location, horizontalSizeClass: horizontalSizeClass)
                DashboardActionsCard(
                    isDuplicating: $isDuplicating,
                    onExportPDF: exportPDF,
                    onExportCSV: exportCSV,
                    onDuplicate: duplicateLocation
                )
                LastUpdatedRow(updatedAt: location.updatedAt)
                Spacer(minLength: 24)
            }
            .padding(.horizontal, horizontalSizeClass == .compact ? 16 : 24)
            .padding(.top, horizontalSizeClass == .compact ? 20 : 28)
        }
        .background(Color(.systemGroupedBackground))
        .sheet(item: $shareItem) { item in
            ShareSheet(activityItems: [item.url])
        }
        .alert("Duplicate failed", isPresented: .constant(duplicateError != nil)) {
            Button("OK") { duplicateError = nil }
        } message: {
            if let msg = duplicateError { Text(msg) }
        }
    }

    private func exportPDF() {
        guard let data = LocationExportService.exportToPDF(location) else { return }
        let fileName = "\(location.name.filter { $0.isLetter || $0.isNumber }).pdf"
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        do {
            try data.write(to: temp)
            shareItem = ShareableItem(url: temp)
            HapticHelper.exportSuccess()
        } catch {
            duplicateError = "Could not create PDF: \(error.localizedDescription)"
        }
    }

    private func exportCSV() {
        let csv = LocationExportService.exportToCSV(location)
        let fileName = "\(location.name.filter { $0.isLetter || $0.isNumber }).csv"
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        do {
            try csv.write(to: temp, atomically: true, encoding: .utf8)
            shareItem = ShareableItem(url: temp)
            HapticHelper.exportSuccess()
        } catch {
            duplicateError = "Could not create CSV: \(error.localizedDescription)"
        }
    }

    private func duplicateLocation() {
        isDuplicating = true
        duplicateError = nil
        Task {
            do {
                let dataService = DataManagementServiceFactory.createDataManagementService()
                if let dm = dataService as? LocalDataService {
                    dm.setContext(modelContext)
                    _ = try await dm.duplicateLocation(location)
                    await MainActor.run {
                        isDuplicating = false
                        onDuplicate?()
                        dismiss()
                    }
                } else {
                    await MainActor.run {
                        isDuplicating = false
                        duplicateError = "Data service not available"
                    }
                }
            } catch {
                await MainActor.run {
                    isDuplicating = false
                    duplicateError = error.localizedDescription
                }
            }
        }
    }
}

// MARK: - Location Information Card (with Site Name)

struct LocationInfoCard: View {
    let location: Location

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(spacing: 14) {
                // Site Name
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Site Name")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(location.name)
                            .font(.headline)
                            .foregroundColor(.primary)
                            .accessibilityIdentifier("overview_site_name")
                            .accessibilityLabel("Site name: \(location.name)")
                    }
                    Spacer()
                }
                // Address
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Address")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(location.address)
                            .font(.subheadline)
                            .foregroundColor(.primary)
                    }
                    Spacer()
                }
                // Comment (if exists)
                if !location.comment.isEmpty {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Comment")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(location.comment)
                                .font(.subheadline)
                                .foregroundColor(.primary)
                                .italic()
                        }
                        Spacer()
                    }
                }
                // Module Type
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Type")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        LocationTypeBadge(locationType: location.locationType)
                    }
                    Spacer()
                }
            }
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        )
    }
}

// MARK: - Dashboard Actions Card

private struct DashboardActionsCard: View {
    @Binding var isDuplicating: Bool
    let onExportPDF: () -> Void
    let onExportCSV: () -> Void
    let onDuplicate: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Actions")
                .font(.headline)
                .fontWeight(.semibold)
            VStack(spacing: 0) {
                Button {
                    onExportPDF()
                } label: {
                    Label(String(localized: "overview.export_pdf"), systemImage: "doc.fill")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityIdentifier("overview_export_pdf")
                .accessibilityLabel("Export PDF")
                Divider()
                Button {
                    onExportCSV()
                } label: {
                    Label(String(localized: "overview.export_csv"), systemImage: "tablecells.fill")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityLabel("Export CSV")
                Divider()
                Button {
                    onDuplicate()
                } label: {
                    HStack {
                        Label("Duplicate Location", systemImage: "doc.on.doc.fill")
                        Spacer()
                        if isDuplicating {
                            ProgressView()
                        }
                    }
                }
                .disabled(isDuplicating)
            }
            .padding(4)
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        )
    }
}

// MARK: - Last Updated Row

private struct LastUpdatedRow: View {
    let updatedAt: Date

    var body: some View {
        HStack {
            Text("Modified")
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
            Text(updatedAt, style: .relative)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
    }
}

// MARK: - Scores Card

struct ScoresCard: View {
    let location: Location
    let horizontalSizeClass: UserInterfaceSizeClass?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Scores")
                .font(.headline)
                .fontWeight(.semibold)

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                horizontalSizeClass == .regular ? GridItem(.flexible()) : nil
            ].compactMap { $0 }, spacing: horizontalSizeClass == .compact ? 16 : 20) {
                MetricCard(
                    title: "Foot Traffic",
                    value: getFootTrafficDisplayValue(),
                    subtitle: "daily visitors",
                    score: location.generalMetrics?.getRating(for: .footTraffic) ?? 0,
                    color: .blue
                )
                MetricCard(
                    title: "Net Profit",
                    value: getNetProfitDisplayValue(),
                    subtitle: "projected",
                    score: getNetProfitScore(),
                    color: .green
                )
                MetricCard(
                    title: "Demographic Fit",
                    value: getDemographicFitDisplayValue(),
                    subtitle: "target audience",
                    score: location.generalMetrics?.getRating(for: .targetDemographic) ?? 0,
                    color: .purple
                )
                MetricCard(
                    title: "Competition",
                    value: getCompetitionDisplayValue(),
                    subtitle: "market position",
                    score: location.generalMetrics?.getRating(for: .competition) ?? 0,
                    color: .orange
                )
            }
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        )
    }

    private func getFootTrafficDisplayValue() -> String {
        let rating = location.generalMetrics?.getRating(for: .footTraffic) ?? 0
        return rating == 0 ? "Unknown" : "\(rating)/5"
    }

    private func getDemographicFitDisplayValue() -> String {
        let rating = location.generalMetrics?.getRating(for: .targetDemographic) ?? 0
        return rating == 0 ? "Unknown" : "\(rating)/5"
    }

    private func getCompetitionDisplayValue() -> String {
        let rating = location.generalMetrics?.getRating(for: .competition) ?? 0
        return rating == 0 ? "Unknown" : "\(rating)/5"
    }

    private func getNetProfitDisplayValue() -> String {
        guard let financials = location.financials,
              let footTraffic = financials.footTrafficDaily,
              footTraffic > 0 else {
            return "Unknown"
        }
        return String(format: "$%.2f", financials.netMonthly)
    }

    private func getNetProfitScore() -> Int {
        guard let financials = location.financials,
              let footTraffic = financials.footTrafficDaily,
              footTraffic > 0 else {
            return 0
        }
        return Int((financials.perVendMarginPct) * 20)
    }
}

// MARK: - Metric Card

struct MetricCard: View {
    let title: String
    let value: String
    let subtitle: String
    let score: Int
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                Spacer()
                if score == 0 {
                    Text("N/A")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                } else {
                    Text("\(score)/5")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(getDecisionColor(for: Double(score)))
                }
            }
            if score == 0 {
                Text("Unknown")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            } else {
                Text(getMetricDescription(for: title, score: score))
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(getDecisionColor(for: Double(score)).opacity(0.2), lineWidth: 1)
                )
        )
        .contentShape(Rectangle())
    }

    private func getMetricDescription(for title: String, score: Int) -> String {
        switch title {
        case "Foot Traffic": return getFootTrafficDescription(score: score)
        case "Audience Fit", "Demographic Fit": return getTargetDemoFitDescription(score: score)
        case "Competition": return getNearbyCompetitionDescription(score: score)
        case "Commission": return getHostCommissionDescription(score: score)
        case "Access": return getParkingTransitDescription(score: score)
        case "Visibility": return getVisibilityAccessibilityDescription(score: score)
        case "Security": return getSecurityDescription(score: score)
        case "Amenities": return getAdjacentAmenitiesDescription(score: score)
        default: return getGenericDescription(score: score)
        }
    }

    private func getFootTrafficDescription(score: Int) -> String {
        switch score {
        case 0: return "Unknown"
        case 1: return "< 100"
        case 2: return "100-200"
        case 3: return "200-350"
        case 4: return "350-500"
        case 5: return "> 500"
        default: return "N/A"
        }
    }

    private func getTargetDemoFitDescription(score: Int) -> String {
        switch score {
        case 0: return "Unknown"
        case 1: return "Poor fit"
        case 2: return "Mixed, older"
        case 3: return "Neutral mix"
        case 4: return "Good fit"
        case 5: return "Ideal users"
        default: return "N/A"
        }
    }

    private func getNearbyCompetitionDescription(score: Int) -> String {
        switch score {
        case 0: return "Unknown"
        case 1: return "On-site"
        case 2: return "≤2 min walk"
        case 3: return "3-4 min walk"
        case 4: return "5-6 min walk"
        case 5: return "7+ min walk"
        default: return "N/A"
        }
    }

    private func getHostCommissionDescription(score: Int) -> String {
        switch score {
        case 0: return "Unknown"
        case 1: return ">20%"
        case 2: return "15-20%"
        case 3: return "10-15%"
        case 4: return "5-10%"
        case 5: return "0-5%"
        default: return "N/A"
        }
    }

    private func getParkingTransitDescription(score: Int) -> String {
        switch score {
        case 0: return "Unknown"
        case 1: return "No loading"
        case 2: return "Difficult"
        case 3: return "Acceptable"
        case 4: return "Good"
        case 5: return "Dedicated"
        default: return "N/A"
        }
    }

    private func getVisibilityAccessibilityDescription(score: Int) -> String {
        switch score {
        case 0: return "Unknown"
        case 1: return "Hidden"
        case 2: return "Side corridor"
        case 3: return "Secondary flow"
        case 4: return "Clear sightline"
        case 5: return "Prime spot"
        default: return "N/A"
        }
    }

    private func getSecurityDescription(score: Int) -> String {
        switch score {
        case 0: return "Unknown"
        case 1: return "No CCTV"
        case 2: return "Limited"
        case 3: return "Part-time"
        case 4: return "CCTV + staff"
        case 5: return "Full security"
        default: return "N/A"
        }
    }

    private func getAdjacentAmenitiesDescription(score: Int) -> String {
        switch score {
        case 0: return "Unknown"
        case 1: return "None"
        case 2: return "1 booster"
        case 3: return "2 boosters"
        case 4: return "3 boosters"
        case 5: return "4+ boosters"
        default: return "N/A"
        }
    }

    private func getGenericDescription(score: Int) -> String {
        switch score {
        case 0: return "Unknown"
        case 5: return "Excellent"
        case 4: return "Good"
        case 3: return "Fair"
        case 2: return "Poor"
        case 1: return "Very Poor"
        default: return "N/A"
        }
    }

    private func getDecisionColor(for score: Double) -> Color {
        switch score {
        case 0: return .gray
        case 4.0...5.0: return .green
        case 3.0..<4.0: return .orange
        default: return .red
        }
    }
}

// MARK: - Score Breakdown Card

struct ScoreBreakdownCard: View {
    let location: Location

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Score Breakdown")
                .font(.headline)
                .fontWeight(.semibold)
            VStack(spacing: 12) {
                ScoreRow(title: "Foot Traffic", score: location.generalMetrics?.footTrafficRating ?? 0, color: .blue, weight: "15%")
                ScoreRow(title: "Audience Fit", score: location.generalMetrics?.getRating(for: .targetDemographic) ?? 0, color: .purple, weight: "12%")
                ScoreRow(title: "Competition", score: location.generalMetrics?.getRating(for: .competition) ?? 0, color: .orange, weight: "12%")
                ScoreRow(title: "Access", score: location.generalMetrics?.getRating(for: .parkingTransit) ?? 0, color: .teal, weight: "18%")
                ScoreRow(title: location.locationType.displayName, score: Int(getModuleSpecificScore()), color: .indigo, weight: "25%")
                ScoreRow(title: "Commission", score: location.generalMetrics?.getRating(for: .hostCommission) ?? 0, color: .green, weight: "18%")
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        )
    }

    private func getModuleSpecificScore() -> Double {
        switch location.locationType.type {
        case .office:
            if let officeMetrics = location.officeMetrics { return officeMetrics.calculateOverallScore() }
        case .hospital:
            if let hospitalMetrics = location.hospitalMetrics { return hospitalMetrics.calculateOverallScore() }
        case .school:
            if let schoolMetrics = location.schoolMetrics { return schoolMetrics.calculateOverallScore() }
        case .residential:
            if let residentialMetrics = location.residentialMetrics { return residentialMetrics.calculateOverallScore() }
        case .industrial:
            if let industrialMetrics = location.industrialMetrics { return industrialMetrics.calculateOverallScore() }
        }
        return 0.0
    }
}

// MARK: - Score Row

struct ScoreRow: View {
    let title: String
    let score: Int
    let color: Color
    let weight: String

    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundColor(.primary)
            Spacer()
            HStack(spacing: 6) {
                if score == 0 {
                    Text("N/A")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                } else {
                    Text("\(score)/5")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(color)
                }
                Text("(\(weight))")
                    .font(.caption)
                    .foregroundColor(.secondary)
                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { star in
                        Image(systemName: score == 0 || star > score ? "star" : "star.fill")
                            .foregroundColor(score == 0 ? .gray.opacity(0.3) : (star <= score ? color : .gray.opacity(0.3)))
                            .font(.caption)
                    }
                }
            }
        }
    }
}

// MARK: - Performance Overview Card

struct PerformanceOverviewCard: View {
    let location: Location

    var body: some View {
        VStack(spacing: 20) {
            HStack(spacing: 36) {
                VStack(spacing: 10) {
                    ReusableGaugeView(
                        score: overallScore,
                        maxScore: 5.0,
                        size: .large,
                        showBackground: true,
                        animate: true
                    )
                }
                VStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Image(systemName: decisionIcon)
                                .foregroundColor(decisionColor)
                                .font(.title2)
                            Text(recommendationTitle)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(decisionColor)
                        }
                        Text(recommendationDescription)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.leading)
                            .lineLimit(3)
                    }
                }
            }
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        )
        .accessibilityIdentifier("overview_decision")
        .accessibilityLabel("Recommendation: \(recommendationTitle)")
    }

    private var overallScore: Double {
        guard let generalMetrics = location.generalMetrics else { return 0.0 }
        let moduleScore = getModuleSpecificScore()
        return generalMetrics.calculateWeightedOverallScore(moduleSpecificScore: moduleScore) * 5.0
    }

    private func getModuleSpecificScore() -> Double {
        switch location.locationType.type {
        case .office:
            if let officeMetrics = location.officeMetrics { return officeMetrics.calculateOverallScore() }
        case .hospital:
            if let hospitalMetrics = location.hospitalMetrics { return hospitalMetrics.calculateOverallScore() }
        case .school:
            if let schoolMetrics = location.schoolMetrics { return schoolMetrics.calculateOverallScore() }
        case .residential:
            if let residentialMetrics = location.residentialMetrics { return residentialMetrics.calculateOverallScore() }
        case .industrial:
            if let industrialMetrics = location.industrialMetrics { return industrialMetrics.calculateOverallScore() }
        }
        return 0.0
    }

    private var decision: LocationDecision {
        let score = overallScore
        if score == 0.0 { return .pass }
        switch score {
        case 4.0...5.0: return .greenlight
        case 3.0..<4.0: return .watchlist
        default: return .pass
        }
    }

    private var decisionColor: Color {
        if overallScore == 0.0 { return .gray }
        switch decision {
        case .greenlight: return .green
        case .watchlist: return .orange
        case .pass: return .red
        }
    }

    private var decisionIcon: String {
        if overallScore == 0.0 { return "exclamationmark.triangle" }
        switch decision {
        case .greenlight: return "checkmark.circle.fill"
        case .watchlist: return "exclamationmark.triangle.fill"
        case .pass: return "xmark.circle.fill"
        }
    }

    private var recommendationTitle: String {
        if overallScore == 0.0 { return "Insufficient Data" }
        switch decision {
        case .greenlight: return "Proceed"
        case .watchlist: return "Monitor"
        case .pass: return "Reconsider"
        }
    }

    private var recommendationDescription: String {
        if overallScore == 0.0 {
            return "At least 3 metrics need to be rated before calculating a meaningful score. Continue evaluating key factors."
        }
        switch decision {
        case .greenlight: return "Location meets all criteria. Ready for implementation."
        case .watchlist: return "Location has potential but needs improvement in key areas."
        case .pass: return "Location doesn't meet minimum requirements. Consider alternatives."
        }
    }
}

// MARK: - Previews

struct DashboardView_Previews: PreviewProvider {
    static var previews: some View {
        if let (container, location) = makePreviewData() {
            DashboardView(location: location, selectedTab: .constant(0))
                .modelContainer(container)
                .environmentObject(SharedModelContext.shared)
        } else {
            Text("Preview unavailable")
        }
    }

    private static func makePreviewData() -> (ModelContainer, Location)? {
        guard let container = PreviewModelContainer.make() else { return nil }
        let context = container.mainContext
        let locationType = LocationType(type: .office)
        let location = Location(name: "Sample Office", address: "123 Main St", comment: "Test location", locationType: locationType)
        location.generalMetrics = GeneralMetrics()
        location.financials = Financials()
        location.scorecard = Scorecard()
        context.insert(location)
        return (container, location)
    }
}
