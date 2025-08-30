import SwiftUI
import SwiftData

@main
struct VendingLocationEvaluatorApp: App {
    @State private var isDataCleanupComplete = false
    
    var body: some Scene {
        WindowGroup {
            if isDataCleanupComplete {
                ContentView()
                    .modelContainer(createModelContainer())
            } else {
                DataCleanupView(isComplete: $isDataCleanupComplete)
                    .modelContainer(createModelContainer())
            }
        }
    }
    
    private func createModelContainer() -> ModelContainer {
        // First, try to create a container with the default configuration
        do {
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
            
            let modelConfiguration = ModelConfiguration(schema: schema)
            
            // Try to create the container
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            print("✅ ModelContainer created successfully with default configuration")
            
            // Initialize the error handler
            let context = container.mainContext
            _ = SwiftDataErrorHandler(modelContext: context)
            
            // Set up notification for unrecoverable errors
            NotificationCenter.default.addObserver(
                forName: NSNotification.Name("SwiftDataUnrecoverableError"),
                object: nil,
                queue: .main
            ) { notification in
                print("🚨 SwiftData unrecoverable error detected - attempting data store reset")
                self.handleUnrecoverableError(container: container)
            }
            
            return container
            
        } catch {
            print("❌ Failed to create ModelContainer with default configuration: \(error)")
            print("🔄 Attempting to create fresh container...")
            
            // If that fails, try to create a completely fresh container
            do {
                // Clear any existing database files from ALL possible locations
                clearAllDatabaseFiles()
                
                // Create a fresh container with a custom URL to avoid conflicts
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
                
                // Create a custom configuration with a fresh database URL
                let customURL = getFreshDatabaseURL()
                let modelConfiguration = ModelConfiguration(schema: schema, url: customURL)
                
                let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
                print("✅ Fresh ModelContainer created successfully at: \(customURL)")
                
                // Initialize the error handler for fresh container too
                let context = container.mainContext
                _ = SwiftDataErrorHandler(modelContext: context)
                
                // Set up notification for unrecoverable errors
                NotificationCenter.default.addObserver(
                    forName: NSNotification.Name("SwiftDataUnrecoverableError"),
                    object: nil,
                    queue: .main
                ) { notification in
                    print("🚨 SwiftData unrecoverable error detected in fresh container - attempting data store reset")
                    self.handleUnrecoverableError(container: container)
                }
                
                return container
                
            } catch {
                print("❌ Failed to create fresh ModelContainer: \(error)")
                fatalError("Could not create ModelContainer: \(error)")
            }
        }
    }
    
    private func clearAllDatabaseFiles() {
        print("🔄 Clearing all database files...")
        
        // Clear from Documents directory
        if let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            let documentsDBURL = documentsPath.appendingPathComponent("default.store")
            deleteFileIfExists(at: documentsDBURL, description: "Documents directory")
        }
        
        // Clear from Library/Application Support directory (where SwiftData actually stores)
        if let libraryPath = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first {
            let appSupportPath = libraryPath.appendingPathComponent("Application Support")
            let appSupportDBURL = appSupportPath.appendingPathComponent("default.store")
            deleteFileIfExists(at: appSupportDBURL, description: "Application Support directory")
            
            // Also try the full path that appears in the error logs
            let fullPath = libraryPath.appendingPathComponent("Application Support/default.store")
            deleteFileIfExists(at: fullPath, description: "Full Application Support path")
        }
        
        // Clear stored data
        UserDefaults.standard.removeObject(forKey: "DataSchemaVersion")
        UserDefaults.standard.removeObject(forKey: "current_user")
        
        print("🔄 Database cleanup completed")
    }
    
    private func handleUnrecoverableError(container: ModelContainer) {
        print("🔄 Handling unrecoverable SwiftData error...")
        
        do {
            let context = container.mainContext
            
            // Try to rollback first
            context.rollback()
            
            // Clear all data as a last resort
            let locations = try context.fetch(FetchDescriptor<Location>())
            for location in locations {
                context.delete(location)
            }
            
            try context.save()
            print("✅ Data store reset successful")
            
            // Post notification that the app should restart
            NotificationCenter.default.post(
                name: NSNotification.Name("SwiftDataResetComplete"),
                object: nil
            )
            
        } catch {
            print("❌ Failed to reset data store: \(error)")
            // At this point, we might need to force quit the app
            // But let's try one more time with a fresh container
        }
    }
    
    private func deleteFileIfExists(at url: URL, description: String) {
        do {
            if FileManager.default.fileExists(atPath: url.path) {
                try FileManager.default.removeItem(at: url)
                print("🔄 Deleted database file from \(description): \(url.path)")
            } else {
                print("ℹ️ No database file found in \(description): \(url.path)")
            }
        } catch {
            print("❌ Error deleting database from \(description): \(error)")
        }
    }
    
    private func getFreshDatabaseURL() -> URL {
        // Create a fresh database URL with timestamp to avoid conflicts
        let timestamp = Int(Date().timeIntervalSince1970)
        let fileName = "fresh_database_\(timestamp).store"
        
        if let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            return documentsPath.appendingPathComponent(fileName)
        } else {
            // Fallback to temporary directory
            return FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        }
    }
}
