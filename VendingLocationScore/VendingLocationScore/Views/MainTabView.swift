import SwiftUI
import SwiftData

/// Main tab bar view following iOS Human Interface Guidelines
/// Provides primary navigation through bottom tab bar
struct MainTabView: View {
    @State private var selectedTab = 0
    let authService: AuthenticationService?
    
    init(authService: AuthenticationService? = nil) {
        self.authService = authService
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Locations Tab
            LocationListView()
                .tabItem {
                    Label("Locations", systemImage: "mappin.and.ellipse")
                }
                .tag(0)

            // Settings Tab
            SettingsTab(authService: authService)
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
                .tag(1)
        }
    }
}

// MARK: - Settings Tab

/// Settings and preferences
struct SettingsTab: View {
    @Environment(\.modelContext) private var context
    let authService: AuthenticationService?
    
    init(authService: AuthenticationService? = nil) {
        self.authService = authService
    }
    
    var body: some View {
        NavigationStack {
            List {
                Section("App") {
                    NavigationLink(destination: AboutView()) {
                        Label("About", systemImage: "info.circle")
                    }
                    
                    NavigationLink(destination: DataManagementView()) {
                        Label("Data Management", systemImage: "externaldrive")
                    }
                }
                
                Section("Appearance") {
                    NavigationLink(destination: AppearanceSettingsView()) {
                        Label("Display & Brightness", systemImage: "sun.max")
                    }
                }
                
                Section("Account") {
                    if let authService = authService {
                        Button(role: .destructive) {
                            authService.signOut()
                        } label: {
                            Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                        }
                    }
                }
                
                Section("Debug") {
                    if AppConfig.isDebugMode {
                        NavigationLink(destination: DebugView()) {
                            Label("Debug Info", systemImage: "ladybug")
                        }
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

// MARK: - Supporting Views

// StatCard is defined in StandardUIComponents.swift and reused here

// Placeholder views for settings sections
struct AboutView: View {
    var body: some View {
        List {
            Section {
                HStack {
                    Text("Version")
                    Spacer()
                    Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                        .foregroundStyle(.secondary)
                }
            }
            
            Section {
                Text("Vending Location Evaluator helps you assess and compare potential vending machine locations based on multiple metrics.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct DataManagementView: View {
    @Environment(\.modelContext) private var context
    @State private var locationCount = 0
    @State private var showingDeleteAllAlert = false
    
    var body: some View {
        List {
            Section {
                HStack {
                    Text("Total Locations")
                    Spacer()
                    Text("\(locationCount)")
                        .foregroundStyle(.secondary)
                }
            }
            
            Section {
                Button(role: .destructive) {
                    showingDeleteAllAlert = true
                } label: {
                    Label("Delete All Data", systemImage: "trash")
                }
            } footer: {
                Text("This will permanently delete all locations and cannot be undone.")
            }
        }
        .navigationTitle("Data Management")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadLocationCount()
        }
        .alert("Delete All Data?", isPresented: $showingDeleteAllAlert) {
            Button("Delete", role: .destructive) {
                deleteAllData()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete all \(locationCount) locations. This action cannot be undone.")
        }
    }
    
    private func loadLocationCount() async {
        do {
            let descriptor = FetchDescriptor<Location>()
            let locations = try context.fetch(descriptor)
            locationCount = locations.count
        } catch {
            DebugLog.log("❌ Error loading location count: \(error)")
        }
    }
    
    private func deleteAllData() {
        do {
            let descriptor = FetchDescriptor<Location>()
            let locations = try context.fetch(descriptor)
            for location in locations {
                context.delete(location)
            }
            try context.save()
            locationCount = 0
            HapticHelper.warning()
        } catch {
            DebugLog.log("❌ Error deleting all data: \(error)")
        }
    }
}

struct AppearanceSettingsView: View {
    @AppStorage("appearance_mode") private var appearanceMode = "system"
    
    var body: some View {
        List {
            Section {
                Picker("Appearance", selection: $appearanceMode) {
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                    Text("System").tag("system")
                }
                .pickerStyle(.inline)
            } header: {
                Text("Color Scheme")
            }
        }
        .navigationTitle("Display & Brightness")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct DebugView: View {
    @Environment(\.modelContext) private var context
    @State private var debugInfo: [String: String] = [:]
    
    var body: some View {
        List {
            Section("System Info") {
                ForEach(debugInfo.keys.sorted(), id: \.self) { key in
                    HStack {
                        Text(key)
                        Spacer()
                        Text(debugInfo[key] ?? "")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                    }
                }
            }
        }
        .navigationTitle("Debug Info")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            loadDebugInfo()
        }
    }
    
    private func loadDebugInfo() {
        debugInfo = [
            "Debug Mode": "\(AppConfig.isDebugMode)",
            "Model Context": "\(type(of: context))",
            "iOS Version": UIDevice.current.systemVersion,
            "Device": UIDevice.current.model
        ]
    }
}

#Preview {
    MainTabView()
        .modelContainer(for: [Location.self])
}
