import SwiftUI
import SwiftData

struct ModuleDetailsView: View {
    let location: Location
    let onDataChanged: () -> Void
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.modelContext) private var context
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: horizontalSizeClass == .compact ? 20 : 24) {
                // Module Metrics Display (this includes the header for Office)
                ModuleMetricsSection(location: location, onDataChanged: onDataChanged)
                
                // Module Specific Fields
                ModuleSpecificFields(location: location, onDataChanged: onDataChanged)
                
                // Bottom spacing
                Spacer(minLength: 20)
            }
            .padding(.horizontal, horizontalSizeClass == .compact ? 16 : 24)
            .padding(.top, horizontalSizeClass == .compact ? 16 : 24)
        }
        .navigationTitle("\(location.locationType.displayName) Details")
        .background(Color(.systemGroupedBackground))
        .onTapGesture {
            hideKeyboard()
        }
        .gesture(
            DragGesture()
                .onEnded { value in
                    if value.translation.height > 50 {
                        hideKeyboard()
                    }
                }
        )
    }
    
    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

struct ModuleDetailsView_Previews: PreviewProvider {
    static var previews: some View {
        if let (container, location) = makePreviewData() {
            ModuleDetailsView(location: location, onDataChanged: {})
                .modelContainer(container)
                .environmentObject(SharedModelContext.shared)
        } else {
            Text("Preview unavailable")
        }
    }

    private static func makePreviewData() -> (ModelContainer, Location)? {
        guard let container = PreviewModelContainer.make() else { return nil }
        let context = container.mainContext
        let locationType = LocationType(type: .residential)
        let location = Location(name: "Sample Residential", address: "123 Home St", comment: "Test residential location", locationType: locationType)
        location.generalMetrics = GeneralMetrics()
        location.financials = Financials()
        location.scorecard = Scorecard()
        context.insert(location)
        return (container, location)
    }
}
