import SwiftUI
import SwiftData

private struct ShareableItem: Identifiable {
    let id = UUID()
    let url: URL
}

struct LocationDetailView: View {
    let location: Location

    @Environment(\.modelContext) private var context

    @State private var shareItem: ShareableItem?
    @State private var exportError: String?

    var body: some View {
        List {
            // Performance overview — taps into ScorecardView
            Section {
                NavigationLink(destination: ScorecardView(location: location)) {
                    PerformanceOverviewCard(location: location)
                }
                .buttonStyle(PlainButtonStyle())
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)

            // Location info row — taps into LocationDetailsView
            Section {
                NavigationLink(destination: LocationDetailsView(location: location, onDataChanged: saveLocation)) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(location.name)
                            .font(.headline)
                        Text(location.address)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if !location.comment.isEmpty {
                            Text(location.comment)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .italic()
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            // Evaluation sections
            Section("Evaluate") {
                NavigationLink(destination: CentralizedMetricsView(location: location, onDataChanged: saveLocation)) {
                    Label("General Metrics", systemImage: "chart.bar.xaxis")
                }
                NavigationLink(destination: ModuleDetailsView(location: location, onDataChanged: saveLocation)) {
                    Label("\(location.locationType.displayName) Metrics", systemImage: location.locationType.type.icon)
                }
                NavigationLink(destination: FinancialsView(location: location, onDataChanged: saveLocation)) {
                    Label("Financials", systemImage: "chart.line.uptrend.xyaxis")
                }
            }

            // Actions
            Section("Actions") {
                Button { exportPDF() } label: {
                    Label("Export PDF", systemImage: "doc.fill")
                }
                Button { exportCSV() } label: {
                    Label("Export CSV", systemImage: "tablecells.fill")
                }
            }
        }
        .navigationTitle(location.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $shareItem) { item in
            ShareSheet(activityItems: [item.url])
        }
        .alert("Error", isPresented: .constant(exportError != nil)) {
            Button("OK") { exportError = nil }
        } message: {
            if let msg = exportError { Text(msg) }
        }
    }

    // MARK: - Save

    private func saveLocation() {
        location.updatedAt = Date()
        try? context.save()
    }

    // MARK: - Export

    private func exportPDF() {
        guard let data = LocationExportService.exportToPDF(location) else { return }
        let fileName = "\(location.name.filter { $0.isLetter || $0.isNumber }).pdf"
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        do {
            try data.write(to: temp)
            shareItem = ShareableItem(url: temp)
            HapticHelper.exportSuccess()
        } catch {
            exportError = "Could not create PDF: \(error.localizedDescription)"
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
            exportError = "Could not create CSV: \(error.localizedDescription)"
        }
    }
}

// MARK: - Preview

struct LocationDetailView_Previews: PreviewProvider {
    static var previews: some View {
        if let (container, location) = makePreviewData() {
            NavigationStack {
                LocationDetailView(location: location)
            }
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
