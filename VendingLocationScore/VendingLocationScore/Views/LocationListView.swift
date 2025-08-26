import SwiftUI
import SwiftData

/**
 * LocationListView - Optimized for Performance
 * 
 * This view implements several performance optimizations to reduce the lag when loading locations:
 * 
 * 1. Score Caching: Location scores are cached and only recalculated when metrics change
 * 2. Lazy Metric Initialization: Metrics are only created when explicitly requested
 * 3. Background Cache Pre-warming: Scores are calculated in background after loading
 * 4. Periodic Cache Cleanup: Old caches are cleared to manage memory
 * 5. Performance Monitoring: Real-time tracking of load times and cache status
 * 
 * Expected Results:
 * - First load: ~1-2 seconds (calculating and caching scores)
 * - Subsequent loads: ~0.1-0.3 seconds (using cached scores)
 * - New location display: Immediate (using cached score)
 */
struct LocationListView: View {
    @Environment(\.modelContext) private var context
    @State private var lazyLoadingService: LazyLoadingService<Location, LocationRepository>?
    @StateObject private var memoryMonitor = MemoryMonitor()
    @State private var showingCreateLocation = false
    @State private var showingDeleteAlert = false
    @State private var locationToDelete: Location?
    
    // Performance monitoring
    @State private var lastLoadTime: Date?
    @State private var loadDuration: TimeInterval = 0
    
    init() {
        // Initialize without the service - will be created when context is available
    }
    
    var body: some View {
        NavigationView {
            VStack {
                // Content
                if let service = lazyLoadingService {
                    if service.items.isEmpty && !service.isLoading {
                        emptyStateView
                    } else {
                        locationList
                    }
                    
                    // Loading Indicator
                    if service.isLoading {
                        loadingIndicator
                    }
                    
                    // Error View
                    if let errorMessage = service.errorMessage {
                        errorView(message: errorMessage)
                    }
                } else {
                    // Service not initialized yet
                    ProgressView("Initializing...")
                }
            }
            .navigationTitle("Locations")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack {
                        Button(action: {
                            showingCreateLocation = true
                        }) {
                            Image(systemName: "plus")
                        }
                        
                        Button(action: {
                            Task {
                                await refreshWithPerformanceMonitoring()
                            }
                        }) {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                }
                
                ToolbarItem(placement: .navigationBarLeading) {
                    // Show storage type indicator and performance info
                    HStack(spacing: 8) {
                        Image(systemName: "iphone")
                            .foregroundColor(.blue)
                        Text("Local")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        if AppConfig.isDebugMode && loadDuration > 0 {
                            Divider()
                                .frame(height: 12)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Load: \(String(format: "%.2fs", loadDuration))")
                                    .font(.caption2)
                                    .foregroundColor(loadDuration < 0.5 ? .green : loadDuration < 1.0 ? .orange : .red)
                                
                                if let lastLoad = lastLoadTime {
                                    Text("\(lastLoad, style: .time)")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                
                                // Cache status
                                if let service = lazyLoadingService {
                                    let totalCount = service.items.count
                                    Text("Items: \(totalCount)")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .sheet(isPresented: $showingCreateLocation) {
                CreateLocationView(
                    onLocationCreated: { location in
                        // Location has been successfully saved to database
                        // Insert it immediately for instant visual feedback
                        print("📍 Location created and saved: \(location.name)")
                        print("📍 Inserting to UI list immediately")
                        
                        // Instant UI update - insert at top of list
                        lazyLoadingService?.insertNewItem(location)
                        
                        // No background operations - just pure UI update
                        print("📍 Item added to UI list, count: \(lazyLoadingService?.items.count ?? 0)")
                    },
                    modelContext: context
                )
            }
            .alert("Delete Location", isPresented: $showingDeleteAlert) {
                Button("Delete", role: .destructive) {
                    if let location = locationToDelete {
                        Task {
                            await deleteLocation(location)
                        }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Are you sure you want to delete this location? This action cannot be undone.")
            }
            .onAppear {
                // Create the service if it doesn't exist
                if lazyLoadingService == nil {
                    createLazyLoadingService()
                }
                
                // Start memory monitoring
                memoryMonitor.startMonitoring()
                
                // Only refresh if the service has no items (first load)
                // This prevents interference with newly added items
                if lazyLoadingService?.items.isEmpty == true {
                    Task {
                        await refreshWithPerformanceMonitoring()
                    }
                }
                
                // Set up periodic cache cleanup
                setupPeriodicCacheCleanup()
            }
            .onDisappear {
                // Stop memory monitoring when view disappears
                memoryMonitor.stopMonitoring()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
                // Refresh data when app comes to foreground
                Task {
                    await refreshWithPerformanceMonitoring()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                // Refresh data when app becomes active
                Task {
                    await refreshWithPerformanceMonitoring()
                }
            }
            .refreshable {
                await refreshWithPerformanceMonitoring()
            }
        }
    }
    
    // MARK: - Location List
    private var locationList: some View {
        Group {
            if let service = lazyLoadingService {
                List {
                    ForEach(service.items, id: \.id) { location in
                        NavigationLink(destination: LocationEvaluationView(location: location)) {
                            LocationRowView(location: location)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .onAppear {
                            // Load more items when approaching the end
                            Task {
                                await service.loadMoreIfNeeded(currentItem: location)
                            }
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button("Delete", role: .destructive) {
                                locationToDelete = location
                                showingDeleteAlert = true
                            }
                        }
                    }
                }
                .listStyle(PlainListStyle())
            } else {
                EmptyView()
            }
        }
    }
    
    // MARK: - Empty State View
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "mappin.and.ellipse")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("No Locations Yet")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Create your first location to get started")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Create Location") {
                showingCreateLocation = true
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
    
    // MARK: - Loading Indicator
    private var loadingIndicator: some View {
        HStack {
            ProgressView()
                .scaleEffect(0.8)
            Text("Loading...")
                .foregroundColor(.secondary)
        }
        .padding()
    }
    
    // MARK: - Error View
    private func errorView(message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.title)
                .foregroundColor(.red)
            
            Text("Error")
                .font(.headline)
            
            Text(message)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Retry") {
                Task {
                    await lazyLoadingService?.refresh()
                }
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .background(Color.red.opacity(0.1))
        .cornerRadius(12)
        .padding()
    }
    
    // MARK: - Setup Methods
    
    private func createLazyLoadingService() {
        print("🔧 Creating LazyLoadingService...")
        let locationRepository = LocationRepository(context: context)
        print("🔧 LocationRepository created with context: \(context)")
        
        lazyLoadingService = LazyLoadingService<Location, LocationRepository>(
            repository: locationRepository,
            config: .default,
            sortBy: [SortDescriptor(\.name, order: .forward)] // Default sort by name
        )
        print("🔧 LazyLoadingService created: \(lazyLoadingService != nil)")
    }
    
    // MARK: - Performance Monitoring
    
    private func refreshWithPerformanceMonitoring() async {
        let startTime = Date()
        lastLoadTime = startTime
        
        if AppConfig.isDebugMode {
            print("🚀 Starting location list refresh at: \(startTime)")
        }
        
        await lazyLoadingService?.refresh()
        
        // Pre-warm the score cache in the background for better performance
        prewarmScoreCache()
        
        let endTime = Date()
        loadDuration = endTime.timeIntervalSince(startTime)
        
        if AppConfig.isDebugMode {
            print("✅ Location list refresh completed in: \(String(format: "%.3f", loadDuration)) seconds")
            print("📊 Loaded \(lazyLoadingService?.items.count ?? 0) locations")
            
            // Performance analysis
            if let service = lazyLoadingService {
                let avgScoreCalculationTime = measureAverageScoreCalculationTime(for: service.items)
                print("⚡ Average score calculation time: \(String(format: "%.3f", avgScoreCalculationTime)) seconds")
                
                // Cache analysis
                let cachedCount = service.items.filter { $0.isScoreCached }.count
                let totalCount = service.items.count
                print("📊 Cache status: \(cachedCount)/\(totalCount) locations have cached scores")
                
                if cachedCount > 0 {
                    let firstCached = service.items.first { $0.isScoreCached }
                    if let first = firstCached {
                        print("🔍 First cached location: \(first.name) - \(first.cacheInfo)")
                    }
                }
            }
        }
    }
    
    private func measureAverageScoreCalculationTime(for locations: [Location]) -> TimeInterval {
        guard !locations.isEmpty else { return 0.0 }
        
        let startTime = Date()
        
        // Calculate scores for all locations (this will populate the cache)
        for location in locations {
            _ = location.cachedOverallScore
        }
        
        let endTime = Date()
        let totalTime = endTime.timeIntervalSince(startTime)
        let averageTime = totalTime / Double(locations.count)
        
        return averageTime
    }
    
    /// Pre-warms the score cache for all loaded locations in the background
    private func prewarmScoreCache() {
        guard let service = lazyLoadingService else { return }
        
        Task(priority: .background) {
            if AppConfig.isDebugMode {
                print("🔥 Pre-warming score cache for \(service.items.count) locations...")
            }
            
            let startTime = Date()
            
            // Calculate scores in background to populate cache
            for location in service.items {
                _ = location.cachedOverallScore
            }
            
            let endTime = Date()
            let duration = endTime.timeIntervalSince(startTime)
            
            if AppConfig.isDebugMode {
                print("✅ Score cache pre-warming completed in \(String(format: "%.3f", duration)) seconds")
            }
        }
    }
    
    /// Cleans up old score caches to manage memory usage
    private func cleanupOldScoreCaches() {
        guard let service = lazyLoadingService else { return }
        
        let maxCacheAge: TimeInterval = 600 // 10 minutes
        
        var clearedCount = 0
        for location in service.items {
            if let age = location.cacheAge, age > maxCacheAge {
                location.clearScoreCache()
                clearedCount += 1
            }
        }
        
        if AppConfig.isDebugMode && clearedCount > 0 {
            print("🧹 Cleared \(clearedCount) old score caches (older than \(maxCacheAge/60) minutes)")
        }
    }
    
    /// Sets up periodic cache cleanup to manage memory usage
    private func setupPeriodicCacheCleanup() {
        // Clean up caches every 5 minutes
        Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { _ in
            cleanupOldScoreCaches()
        }
    }
    
    // MARK: - Data Operations
    
    private func deleteLocation(_ location: Location) async {
        do {
            let locationRepository = LocationRepository(context: context)
            try await locationRepository.delete(location)
            
            // Refresh the data with performance monitoring
            await refreshWithPerformanceMonitoring()
            
        } catch {
            print("❌ Error deleting location: \(error)")
        }
    }
}

// Note: MockRepository is no longer needed as we use LocationRepository from the start

// MARK: - Location Row View
struct LocationRowView: View {
    let location: Location
    @State private var currentScore: Double = 0.0
    
    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            // Left side - Location details (vertically distributed)
            LocationInfoDisplay(
                name: location.name,
                address: location.address,
                locationType: location.locationType,
                showBadge: true
            )
            
            Spacer()
            
            // Right side - Score gauge (vertically centered)
            CompactScoreGauge(
                score: currentScore,
                maxScore: 5.0
            )
        }
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
        .cornerRadius(8)
        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
        .onAppear {
            // Use cached score for immediate display - much faster
            updateScoreFromCache()
        }
        .onChange(of: location) { _, newLocation in
            // Only recalculate when location data actually changes
            // This prevents unnecessary calculations during UI updates
            if shouldRecalculateScore(for: newLocation) {
                updateScoreFromCache()
            }
        }
    }
    
    private func updateScoreFromCache() {
        // Use the cached score for immediate display - much faster than calculating
        currentScore = location.cachedOverallScore
    }
    
    private func shouldRecalculateScore(for newLocation: Location) -> Bool {
        // Only recalculate if the location ID changed (actual data change)
        // This prevents unnecessary calculations during UI updates
        return newLocation.id != location.id
    }
}

// MARK: - Location Type Badge
struct LocationTypeBadge: View {
    let locationType: LocationType
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: locationType.type.icon)
                .font(.caption2)
            Text(locationType.displayName)
                .font(.caption)
                .fontWeight(.medium)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(backgroundColor)
        .foregroundColor(.white)
        .cornerRadius(8)
    }
    
    private var backgroundColor: Color {
        switch locationType.type {
        case .office:
            return .blue
        case .hospital:
            return .red
        case .school:
            return .green
        case .residential:
            return .purple
        }
    }
}

#Preview {
    LocationListView()
}


