import SwiftUI
import SwiftData

/// Modern metrics view using the centralized metric system
struct CentralizedMetricsView: View {
    let location: Location
    let onDataChanged: () -> Void
    
    @Environment(\.modelContext) private var context
    @StateObject private var metricService = MetricService.shared
    
    @State private var metricsByCategory: [MetricCategory: [CombinedMetric]] = [:]
    @State private var isLoading = true
    @State private var errorMessage: String?
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [Color.blue.opacity(0.05), Color.purple.opacity(0.02)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            if isLoading {
                ProgressView("Loading metrics...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 20) {
                        // Metrics by Category
                        ForEach(Array(metricsByCategory.keys.sorted(by: { $0.displayName < $1.displayName })), id: \.self) { category in
                            CategorySection(
                                category: category,
                                metrics: metricsByCategory[category] ?? [],
                                onRatingChanged: { metric, rating in
                                    Task {
                                        await saveMetric(metric: metric, rating: rating, notes: metric.notes)
                                    }
                                }
                            )
                        }

                        // Bottom spacing
                        Spacer(minLength: 20)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                }
            }
        }
        .navigationTitle("General Metrics")
        .navigationBarTitleDisplayMode(.large)
        .refreshable {
            await loadMetrics()
        }
        .task {
            await loadMetrics()
        }
        .alert("Error", isPresented: .constant(errorMessage != nil)) {
            Button("OK") {
                errorMessage = nil
            }
        } message: {
            Text(errorMessage ?? "")
        }
    }
    
    @MainActor
    private func loadMetrics() async {
        isLoading = true
        
        do {
            // Get metrics by category
            metricsByCategory = try metricService.getMetricsByCategory(for: location, context: context)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    private func saveMetric(metric: CombinedMetric, rating: Int, notes: String) async {
        do {
            try metricService.updateMetric(
                for: location,
                metricKey: metric.definition.key,
                rating: rating,
                notes: notes,
                context: context
            )
            
            await loadMetrics()
            onDataChanged()
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
            }
        }
    }
}

/// Widget showing overall score and completion
struct OverallScoreWidget: View {
    let score: Double
    let completionPercentage: Double
    let location: Location
    
    private var normalizedScore: Double {
        score / 5.0
    }
    
    private var scoreColor: Color {
        switch score {
        case 0: return .gray
        case 0..<2: return .red
        case 2..<3: return .orange
        case 3..<4: return .yellow
        case 4..<5: return .green
        default: return .blue
        }
    }
    
    var body: some View {
        CardContainer {
            VStack(spacing: 16) {
                HStack {
                    // Score Gauge
                    ReusableGaugeView(
                        score: score,
                        maxScore: 5.0,
                        size: .medium,
                        showBackground: true,
                        animate: true
                    )
                    
                    Spacer()
                    
                    // Score Info
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Overall Score")
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        if score > 0 {
                            Text(String(format: "%.1f/5.0", score))
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(scoreColor)
                        } else {
                            Text("Not rated")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.secondary)
                        }
                        
                        Text("\(Int(completionPercentage))% Complete")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                // Progress Bar
                ProgressView(value: completionPercentage, total: 100) {
                    HStack {
                        Text("Completion Progress")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("\(Int(completionPercentage))%")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.secondary)
                    }
                }
                .progressViewStyle(LinearProgressViewStyle(tint: scoreColor))
            }
        }
    }
}

/// Section for a category of metrics
struct CategorySection: View {
    let category: MetricCategory
    let metrics: [CombinedMetric]
    let onRatingChanged: (CombinedMetric, Int) -> Void

    private var categoryScore: Double {
        let ratedMetrics = metrics.filter { $0.isRated }
        guard !ratedMetrics.isEmpty else { return 0.0 }

        let totalScore = ratedMetrics.reduce(0.0) { sum, metric in
            sum + Double(metric.rating)
        }

        return totalScore / Double(ratedMetrics.count)
    }

    var body: some View {
        CardContainer(accentColor: category.color) {
            VStack(alignment: .leading, spacing: 14) {
                // Category Header
                CategoryHeader(category: category, score: categoryScore)

                // Metrics List
                LazyVStack(spacing: 10) {
                    ForEach(metrics) { metric in
                        MetricRowCard(metric: metric) { rating in
                            onRatingChanged(metric, rating)
                        }
                    }
                }
            }
        }
    }
}

/// Header for a metric category
struct CategoryHeader: View {
    let category: MetricCategory
    let score: Double

    var body: some View {
        HStack(spacing: 10) {
            // Gradient badge matching FinancialSectionCard
            ZStack {
                LinearGradient(
                    gradient: Gradient(colors: [category.color, category.color.opacity(0.72)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .frame(width: 34, height: 34)

                Image(systemName: category.icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
            }

            // Category Info
            VStack(alignment: .leading, spacing: 2) {
                Text(category.displayName)
                    .font(.headline)
                    .fontWeight(.semibold)

                if score > 0 {
                    Text(String(format: "%.1f/5.0", score))
                        .font(.subheadline)
                        .foregroundColor(category.color)
                } else {
                    Text("Not rated")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            // Category Score Gauge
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

/// Row card for individual metrics with inline star rating
struct MetricRowCard: View {
    let metric: CombinedMetric
    let onRatingChanged: (Int) -> Void

    var body: some View {
        HStack(spacing: 12) {
            // Metric Info
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(metric.title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)

                    if metric.isRequired {
                        Text("Required")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(.red)
                            )
                    }
                }

                // Inline star rating
                HStack(spacing: 6) {
                    ForEach(1...5, id: \.self) { star in
                        Button {
                            withAnimation(.spring(response: 0.2, dampingFraction: 0.7)) {
                                onRatingChanged(star)
                            }
                        } label: {
                            Image(systemName: star <= metric.rating ? "star.fill" : "star")
                                .foregroundColor(star <= metric.rating ? metric.category.color : Color(.systemGray4))
                                .font(.system(size: 22))
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }

                Text(metric.isRated ? metric.getRatingDescription() : "Tap a star to rate")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            Spacer()
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

/// Detail view for editing a metric
struct CentralizedMetricDetailView: View {
    let location: Location
    let metric: CombinedMetric
    let onSave: (Int, String) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var selectedRating: Int
    @State private var notes: String
    @State private var isSaving = false
    
    init(location: Location, metric: CombinedMetric, onSave: @escaping (Int, String) -> Void) {
        self.location = location
        self.metric = metric
        self.onSave = onSave
        self._selectedRating = State(initialValue: metric.rating)
        self._notes = State(initialValue: metric.notes)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                LinearGradient(
                    colors: [metric.category.color.opacity(0.1), metric.category.color.opacity(0.05)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                ScrollView {
                    LazyVStack(spacing: 20) {
                        // Metric Info Card
                        MetricInfoCard(metric: metric)
                        
                        // Rating Selector
                        RatingSelector(
                            selectedRating: $selectedRating,
                            metric: metric
                        )
                        
                        // Notes Section
                        NotesInputSection(notes: $notes)
                        
                        Spacer(minLength: 20)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                }
            }
            .navigationTitle(metric.title)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        save()
                    }
                    .fontWeight(.semibold)
                    .disabled(isSaving)
                }
            }
        }
    }
    
    private func save() {
        isSaving = true
        onSave(selectedRating, notes)
        dismiss()
    }
}

/// Info card for metric details
struct MetricInfoCard: View {
    let metric: CombinedMetric
    
    var body: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: metric.category.icon)
                        .font(.title2)
                        .foregroundColor(metric.category.color)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(metric.category.displayName)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Text(metric.title)
                            .font(.headline)
                            .fontWeight(.semibold)
                    }
                    
                    Spacer()
                    
                    if metric.isRequired {
                        Text("Required")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(.red)
                            )
                    }
                }
                
                Text(metric.description)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Rating selector for metrics
struct RatingSelector: View {
    @Binding var selectedRating: Int
    let metric: CombinedMetric
    
    var body: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "star.fill")
                        .foregroundColor(.orange)
                        .font(.title2)
                    
                    Text("Select Rating")
                        .font(.headline)
                        .fontWeight(.semibold)
                }
                
                LazyVStack(spacing: 8) {
                    ForEach(metric.definition.minRating...metric.definition.maxRating, id: \.self) { rating in
                        RatingOptionView(
                            rating: rating,
                            isSelected: rating == selectedRating,
                            metric: metric
                        ) {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                selectedRating = rating
                            }
                        }
                    }
                }
            }
        }
    }
}

/// Individual rating option
struct RatingOptionView: View {
    let rating: Int
    let isSelected: Bool
    let metric: CombinedMetric
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Rating Number
                ZStack {
                    Circle()
                        .fill(isSelected ? metric.category.color : Color(.systemGray6))
                        .frame(width: 32, height: 32)
                    
                    Text("\(rating)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(isSelected ? .white : .secondary)
                }
                
                // Description
                VStack(alignment: .leading, spacing: 2) {
                    Text(metric.definition.getRatingDescription(for: rating))
                        .font(.body)
                        .fontWeight(.medium)
                        .foregroundColor(isSelected ? .primary : .secondary)
                }
                
                Spacer()
                
                // Selection indicator
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(metric.category.color)
                        .font(.title2)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? metric.category.color.opacity(0.1) : Color.clear)
                    .stroke(isSelected ? metric.category.color.opacity(0.3) : Color(.systemGray5), lineWidth: isSelected ? 1.5 : 0.5)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

/// Notes input section
struct NotesInputSection: View {
    @Binding var notes: String
    
    var body: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "note.text")
                        .foregroundColor(.blue)
                        .font(.title2)
                    
                    Text("Notes (Optional)")
                        .font(.headline)
                        .fontWeight(.semibold)
                }
                
                TextEditor(text: $notes)
                    .frame(minHeight: 100)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(.systemBackground))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color(.systemGray5), lineWidth: 0.5)
                            )
                    )
            }
        }
    }
}

struct CentralizedMetricsView_Previews: PreviewProvider {
    static var previews: some View {
        if let (container, location) = makePreviewData() {
            CentralizedMetricsView(location: location, onDataChanged: {})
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
        let location = Location(name: "Sample Office", address: "123 Main St", comment: "Test office location", locationType: locationType)
        context.insert(location)
        return (container, location)
    }
}
