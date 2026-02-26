import SwiftUI
import SwiftData

@main
struct VendingLocationEvaluatorApp: App {
    init() {
        AppConfig.recordLaunchStart()
    }

    private let containerResult: Result<ModelContainer, Error> = {
        Result { try createModelContainer() }
    }()

    var body: some Scene {
        WindowGroup {
            Group {
                switch containerResult {
                case .success(let container):
                    ContentView()
                        .modelContainer(container)
                case .failure(let error):
                    DataLoadErrorView(error: error)
                }
            }
        }
    }

    private static func createModelContainer() throws -> ModelContainer {
        let schema = Schema([
            Location.self,
            LocationType.self,
            OfficeMetrics.self,
            HospitalMetrics.self,
            SchoolMetrics.self,
            ResidentialMetrics.self,
            IndustrialMetrics.self,
            GeneralMetrics.self,
            Financials.self,
            Scorecard.self,
            User.self,
            MetricDefinition.self,
            MetricInstance.self,
            LocationMetrics.self
        ])

        // First, try default configuration
        do {
            let modelConfiguration = ModelConfiguration(schema: schema)
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            DebugLog.log("✅ ModelContainer created successfully with default configuration")
            setupContainer(container)
            return container
        } catch {
            DebugLog.log("❌ Failed to create ModelContainer with default configuration: \(error)")
            DebugLog.log("🔄 Attempting to create fresh container...")
            clearAllDatabaseFiles()
            let customURL = getFreshDatabaseURL()
            let modelConfiguration = ModelConfiguration(schema: schema, url: customURL)
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            DebugLog.log("✅ Fresh ModelContainer created successfully at: \(customURL)")
            setupContainer(container)
            return container
        }
    }

    private static func setupContainer(_ container: ModelContainer) {
        let context = container.mainContext
        _ = SwiftDataErrorHandler(modelContext: context)
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("SwiftDataUnrecoverableError"),
            object: nil,
            queue: .main
        ) { _ in
            DebugLog.log("🚨 SwiftData unrecoverable error detected - attempting data store reset")
            handleUnrecoverableError(container: container)
        }
    }
    
    private static func clearAllDatabaseFiles() {
        DebugLog.log("🔄 Clearing all database files...")
        if let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            let documentsDBURL = documentsPath.appendingPathComponent("default.store")
            deleteFileIfExists(at: documentsDBURL, description: "Documents directory")
        }
        if let libraryPath = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first {
            let appSupportPath = libraryPath.appendingPathComponent("Application Support")
            let appSupportDBURL = appSupportPath.appendingPathComponent("default.store")
            deleteFileIfExists(at: appSupportDBURL, description: "Application Support directory")
            let fullPath = libraryPath.appendingPathComponent("Application Support/default.store")
            deleteFileIfExists(at: fullPath, description: "Full Application Support path")
        }
        UserDefaults.standard.removeObject(forKey: "DataSchemaVersion")
        UserDefaults.standard.removeObject(forKey: "current_user")
        DebugLog.log("🔄 Database cleanup completed")
    }

    private static func handleUnrecoverableError(container: ModelContainer) {
        DebugLog.log("🔄 Handling unrecoverable SwiftData error...")
        do {
            let context = container.mainContext
            context.rollback()
            let locations = try context.fetch(FetchDescriptor<Location>())
            for location in locations {
                context.delete(location)
            }
            try context.save()
            DebugLog.log("✅ Data store reset successful")
            NotificationCenter.default.post(
                name: NSNotification.Name("SwiftDataResetComplete"),
                object: nil
            )
        } catch {
            DebugLog.log("❌ Failed to reset data store: \(error)")
        }
    }

    private static func deleteFileIfExists(at url: URL, description: String) {
        do {
            if FileManager.default.fileExists(atPath: url.path) {
                try FileManager.default.removeItem(at: url)
                DebugLog.log("🔄 Deleted database file from \(description): \(url.path)")
            } else {
                DebugLog.log("ℹ️ No database file found in \(description): \(url.path)")
            }
        } catch {
            DebugLog.log("❌ Error deleting database from \(description): \(error)")
        }
    }

    private static func getFreshDatabaseURL() -> URL {
        let timestamp = Int(Date().timeIntervalSince1970)
        let fileName = "fresh_database_\(timestamp).store"
        if let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            return documentsPath.appendingPathComponent(fileName)
        }
        return FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
    }
}
