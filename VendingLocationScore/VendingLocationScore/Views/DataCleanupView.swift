import SwiftUI
import SwiftData

/// View that handles data cleanup during app startup
struct DataCleanupView: View {
    @Binding var isComplete: Bool
    @Environment(\.modelContext) private var modelContext
    @State private var cleanupService: DataCleanupService?
    @State private var cleanupStatus: CleanupStatus = .starting
    @State private var showResetOption = false
    
    var body: some View {
        VStack(spacing: 24) {
            // Header
            VStack(spacing: 16) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.orange)
                
                Text("Data Validation Required")
                    .font(.title)
                    .fontWeight(.bold)
                
                Text("We need to validate your data to prevent crashes.")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            // Status
            VStack(spacing: 12) {
                switch cleanupStatus {
                case .starting:
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Starting validation...")
                        .font(.headline)
                    
                case .validating:
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Validating data...")
                        .font(.headline)
                    
                case .cleaning:
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Cleaning corrupted data...")
                        .font(.headline)
                    
                case .completed(let result):
                    VStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 40))
                            .foregroundColor(.green)
                        
                        Text("Validation Complete")
                            .font(.headline)
                            .foregroundColor(.green)
                        
                        VStack(spacing: 4) {
                            Text("Total locations: \(result.totalLocations)")
                            Text("Valid: \(result.validLocations)")
                            Text("Fixed: \(result.corruptedLocations)")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                    
                case .failed(let error):
                    VStack(spacing: 8) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 40))
                            .foregroundColor(.red)
                        
                        Text("Validation Failed")
                            .font(.headline)
                            .foregroundColor(.red)
                        
                        Text(error.localizedDescription)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
            }
            
            // Action buttons
            if case .completed = cleanupStatus {
                Button("Continue to App") {
                    isComplete = true
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            } else if case .failed = cleanupStatus {
                VStack(spacing: 12) {
                    Button("Try Again") {
                        startCleanup()
                    }
                    .buttonStyle(.borderedProminent)
                    
                    Button("Reset All Data") {
                        showResetOption = true
                    }
                    .buttonStyle(.bordered)
                    .foregroundColor(.red)
                }
            }
            
            Spacer()
        }
        .padding(24)
        .onAppear {
            // Properly initialize the cleanup service with the actual model context
            cleanupService = DataCleanupService(modelContext: modelContext)
            startCleanup()
        }
        .alert("Reset All Data?", isPresented: $showResetOption) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                resetAllData()
            }
        } message: {
            Text("This will delete all your locations and data. This action cannot be undone.")
        }
    }
    
    private func startCleanup() {
        guard let cleanupService = cleanupService else {
            cleanupStatus = .failed(NSError(domain: "DataCleanup", code: 1, userInfo: [NSLocalizedDescriptionKey: "Cleanup service not initialized"]))
            return
        }
        
        Task {
            do {
                cleanupStatus = .validating
                
                // First validate the data store
                let validationResult = try await cleanupService.validateDataStore()
                
                if validationResult.corruptedLocations > 0 {
                    cleanupStatus = .cleaning
                    
                    // Clean up corrupted data
                    try await cleanupService.cleanupCorruptedData()
                    
                    // Validate again to confirm cleanup
                    let finalResult = try await cleanupService.validateDataStore()
                    cleanupStatus = .completed(finalResult)
                } else {
                    cleanupStatus = .completed(validationResult)
                }
                
            } catch {
                cleanupStatus = .failed(error)
            }
        }
    }
    
    private func resetAllData() {
        guard let cleanupService = cleanupService else {
            cleanupStatus = .failed(NSError(domain: "DataCleanup", code: 1, userInfo: [NSLocalizedDescriptionKey: "Cleanup service not initialized"]))
            return
        }
        
        Task {
            do {
                cleanupStatus = .cleaning
                try await cleanupService.resetDataStore()
                cleanupStatus = .completed(DataStoreValidationResult(
                    totalLocations: 0,
                    validLocations: 0,
                    corruptedLocations: 0,
                    locationResults: []
                ))
            } catch {
                cleanupStatus = .failed(error)
            }
        }
    }
}

// MARK: - Cleanup Status

enum CleanupStatus {
    case starting
    case validating
    case cleaning
    case completed(DataStoreValidationResult)
    case failed(Error)
}

#Preview {
    DataCleanupView(isComplete: .constant(false))
}
