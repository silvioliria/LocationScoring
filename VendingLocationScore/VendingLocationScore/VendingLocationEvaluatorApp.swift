import SwiftUI
import SwiftData

@main
struct VendingLocationEvaluatorApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(createModelContainer())
        }
    }
    
    private func createModelContainer() -> ModelContainer {
        let schema = Schema([
            Location.self,
            LocationType.self,
            OfficeMetrics.self,
            GeneralMetrics.self,
            Financials.self,
            Scorecard.self,
            User.self,
            MetricDefinition.self,
            MetricInstance.self,
            LocationMetrics.self
        ])

        do {
            let config = ModelConfiguration(schema: schema)
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            // IMPORTANT: Do NOT delete user data on migration failure.
            // If the schema has changed in a way that SwiftData cannot handle automatically,
            // implement a VersionedSchema + SchemaMigrationPlan instead of wiping the store.
            // See: https://developer.apple.com/documentation/swiftdata/migratinganappusingswiftdata
            fatalError("ModelContainer creation failed — schema migration required: \(error)")
        }
    }
}
