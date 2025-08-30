import SwiftUI
import SwiftData

/// Main location evaluation view with global save and auto-save functionality.
/// 
/// Features:
/// - Global save button that saves all data across all tabs
/// - Auto-save for all data changes
/// - Keyboard shortcuts (Cmd+S)
/// - Success feedback and error handling
struct LocationEvaluationView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    let location: Location
    @State private var selectedTab = 0
    @State private var isSaving = false
    @State private var saveAlertMessage: String = ""
    @State private var showSaveAlert = false
    @State private var showSaveSuccess = false

    
    var body: some View {
        NavigationStack {
            TabView(selection: $selectedTab) {
                DashboardView(location: location, selectedTab: $selectedTab)
                    .tabItem {
                        Image(systemName: "gauge")
                        Text("Dashboard")
                    }
                    .tag(0)
                
                LocationView(location: location, onDataChanged: refreshData)
                    .tabItem {
                        Image(systemName: "location")
                        Text("Location")
                    }
                    .tag(1)
                
                GeneralMetricsView(location: location, onDataChanged: refreshData)
                    .tabItem {
                        Image(systemName: "chart.bar.xaxis")
                        Text("Metrics")
                    }
                    .tag(2)
                
                // Module-specific metrics tab
                moduleMetricsTab
                    .tag(3)
                
                FinancialsView(location: location, onDataChanged: refreshData)
                    .tabItem {
                        Image(systemName: "chart.line.uptrend.xyaxis")
                        Text("Financials")
                    }
                    .tag(4)
            }

            .navigationTitle(location.name)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: saveAllData) {
                        HStack(spacing: 4) {
                            if isSaving {
                                ProgressView()
                                    .scaleEffect(0.8)
                            } else {
                                Image(systemName: "square.and.arrow.down")
                                    .foregroundColor(.blue)
                            }
                            Text("Save All")
                        }
                        .fontWeight(.semibold)
                    }
                    .disabled(isSaving)
                    .help("Save all data across all tabs")
                    .keyboardShortcut("s", modifiers: .command)
                }
            }
            .onAppear {
                setupTabBarAppearance()
            }

            .alert("Save Changes", isPresented: $showSaveAlert) {
                Button("OK") { }
            } message: {
                Text(saveAlertMessage)
            }

            .overlay {
                if showSaveSuccess {
                    SaveSuccessOverlay()
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                showSaveSuccess = false
                            }
                        }
                }
            }
        }
    }
    
    @ViewBuilder
    private var moduleMetricsTab: some View {
        Group {
            switch location.locationType.type {
            case .office:
                OfficeMetricsView(location: location, onDataChanged: refreshData)
                    .tabItem {
                        Image(systemName: location.locationType.type.icon)
                        Text("Office Metrics")
                    }
            case .hospital:
                HospitalMetricsView(location: location, onDataChanged: refreshData)
                    .tabItem {
                        Image(systemName: location.locationType.type.icon)
                        Text("Hospital Metrics")
                    }
            case .school:
                SchoolMetricsView(location: location, onDataChanged: refreshData)
                    .tabItem {
                        Image(systemName: location.locationType.type.icon)
                        Text("School Metrics")
                    }
            case .residential:
                ResidentialMetricsView(location: location, onDataChanged: refreshData)
                    .tabItem {
                        Image(systemName: location.locationType.type.icon)
                        Text("Residential Metrics")
                    }
            }
        }
    }
    
    private func refreshData() {
        if AppConfig.isDebugMode {
            print("🔄 refreshData() called - auto-saving data changes")
        }
        
        // Auto-save any pending changes to the context
        do {
            try context.save()
            if AppConfig.isDebugMode {
                print("✅ Context auto-saved successfully")
            }
        } catch {
            print("❌ Failed to auto-save context: \(error)")
        }
        
        // Force a refresh by updating the location's timestamp
        // This will trigger SwiftUI to refresh views that depend on this data
        location.updatedAt = Date()
        
        // Save again to persist the timestamp change
        do {
            try context.save()
        } catch {
            print("❌ Failed to save timestamp update: \(error)")
        }
    }
    
    // MARK: - Context-Aware Save Function
    
    private func saveAllData() {
        if AppConfig.isDebugMode {
            print("💾 saveAllData() called - saving all data across all tabs")
        }
        
        Task {
            await MainActor.run {
                isSaving = true
            }
            
            do {
                // Enhanced validation and save all data
                try validateAndSaveContext()
                
                if AppConfig.isDebugMode {
                    print("✅ All data saved successfully")
                }
                
                await MainActor.run {
                    saveAlertMessage = "All data saved successfully across all tabs"
                    showSaveAlert = true
                    isSaving = false
                    showSaveSuccess = true
                }
                
            } catch {
                if AppConfig.isDebugMode {
                    print("❌ Save failed: \(error.localizedDescription)")
                }
                
                await MainActor.run {
                    saveAlertMessage = "Failed to save data: \(error.localizedDescription)"
                    showSaveAlert = true
                    isSaving = false
                }
            }
        }
    }
    

    

    
    // MARK: - Enhanced Save with Context Validation
    
    private func validateAndSaveContext() throws {
        // Ensure all required properties are valid
        if !location.isValid {
            location.forceValidationAndRepair()
        }
        
        // Validate metrics before saving
        if !location.validateBeforeOperation() {
            throw NSError(domain: "LocationValidation", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Location validation failed before saving"
            ])
        }
        
        // Update timestamp
        location.updatedAt = Date()
        
        // Save to context
        try context.save()
    }
    

    
    private func setupTabBarAppearance() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor.systemBackground
        
        // Set the border color (line at top of tab bar)
        appearance.shadowColor = UIColor.separator
        
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }
}

struct LocationEvaluationView_Previews: PreviewProvider {
    static var previews: some View {
        let context = try! ModelContainer(for: Location.self, LocationType.self, OfficeMetrics.self, GeneralMetrics.self, Financials.self, Scorecard.self, User.self, MetricDefinition.self, MetricInstance.self, LocationMetrics.self).mainContext
        
        let locationType = LocationType(type: .office)
        let location = Location(name: "Sample Office", address: "123 Main St", comment: "Test location", locationType: locationType)
        
        // Set up the location
        let generalMetrics = GeneralMetrics()
        let financials = Financials()
        let scorecard = Scorecard()
        
        location.generalMetrics = generalMetrics
        location.financials = financials
        location.scorecard = scorecard
        
        // Insert into context
        context.insert(location)
        
        return LocationEvaluationView(location: location)
            .environmentObject(SharedModelContext.shared)
    }
}

// MARK: - Save Success Overlay

struct SaveSuccessOverlay: View {
    var body: some View {
        VStack {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    .font(.title2)
                Text("Saved Successfully!")
                    .font(.headline)
                    .fontWeight(.semibold)
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemBackground))
                    .shadow(color: .black.opacity(0.1), radius: 8, y: 4)
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, 100)
        .transition(.move(edge: .top).combined(with: .opacity))
        .animation(.easeInOut(duration: 0.3), value: true)
    }
}
