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
    @State private var showingSampleLocationTypePicker = false
    @State private var showingDeleteAlert = false
    @State private var locationToDelete: Location?
    
    // Performance monitoring
    @State private var lastLoadTime: Date?
    @State private var loadDuration: TimeInterval = 0
    
    init() {
        // Initialize without the service - will be created when context is available
    }
    
    var body: some View {
        NavigationStack {
            Group {
                if let service = lazyLoadingService {
                    if service.items.isEmpty && !service.isLoading {
                        emptyStateView
                    } else {
                        locationList
                            .overlay {
                                if service.isLoading {
                                    loadingIndicator
                                }
                            }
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
            .navigationBarTitleDisplayMode(.large)
            .safeAreaInset(edge: .bottom) {
                HStack {
                    Spacer()
                    Button {
                        HapticHelper.selectionChanged()
                        showingCreateLocation = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.title2.weight(.semibold))
                            .foregroundColor(.white)
                            .frame(width: 56, height: 56)
                            .background(Color.accentColor)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.2), radius: 6, x: 0, y: 3)
                    }
                    .accessibilityIdentifier("add_location")
                    .accessibilityLabel("Create new location")
                    .padding(.trailing, 20)
                    .padding(.bottom, 8)
                }
            }
            .sheet(isPresented: $showingCreateLocation) {
                CreateLocationView(
                    onLocationCreated: { location in
                        // Location has been successfully saved to database
                        // Insert it immediately for instant visual feedback
                        DebugLog.log("📍 Location created and saved: \(location.name)")
                        DebugLog.log("📍 Inserting to UI list immediately")
                        
                        // Instant UI update - insert at top of list
                        lazyLoadingService?.insertNewItem(location)
                        
                        // No background operations - just pure UI update
                        DebugLog.log("📍 Item added to UI list, count: \(lazyLoadingService?.items.count ?? 0)")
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
                locationListContent(service: service)
            } else {
                EmptyView()
            }
        }
    }
    
    private func locationListContent(service: LazyLoadingService<Location, LocationRepository>) -> some View {
        List {
            ForEach(service.items, id: \.id) { location in
                locationRow(location: location, service: service)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color(.systemGroupedBackground))
    }
    
    private func locationRow(location: Location, service: LazyLoadingService<Location, LocationRepository>) -> some View {
        NavigationLink(destination: LocationDetailView(location: location)) {
            LocationRowView(location: location)
                .accessibilityIdentifier("location_row_\(location.name)")
        }
        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
        .listRowSeparator(.visible, edges: .all)
        .onAppear {
            // Load more items when approaching the end
            Task {
                await service.loadMoreIfNeeded(currentItem: location)
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            deleteSwipeAction(for: location)
        }
    }
    
    @ViewBuilder
    private func deleteSwipeAction(for location: Location) -> some View {
        Button(role: .destructive) {
            HapticHelper.warning()
            locationToDelete = location
            showingDeleteAlert = true
        } label: {
            Label("Delete", systemImage: "trash")
        }
    }
    
    // MARK: - Empty State View
    private var emptyStateView: some View {
        ContentUnavailableView {
            Label("No Locations", systemImage: "mappin.and.ellipse")
        } description: {
            Text("Start by creating your first location to begin evaluating sites")
        } actions: {
            VStack(spacing: 12) {
                Button {
                    HapticHelper.selectionChanged()
                    showingCreateLocation = true
                } label: {
                    Label("Create Location", systemImage: "plus.circle.fill")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("empty_create_location")
                
                Button {
                    HapticHelper.selectionChanged()
                    showingSampleLocationTypePicker = true
                } label: {
                    Text("Try Sample Location")
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .accessibilityIdentifier("empty_create_sample_location")
            }
        }
        .confirmationDialog("Sample location type", isPresented: $showingSampleLocationTypePicker) {
            ForEach(LocationTypeEnum.allCases, id: \.self) { type in
                Button(type.displayName) { createSampleLocation(type: type) }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Choose module type for the sample location")
        }
    }

    private func createSampleLocation(type: LocationTypeEnum) {
        let sample = LocationManager.shared.createSampleLocation(type: type)
        context.insert(sample)
        do {
            try context.save()
            lazyLoadingService?.insertNewItem(sample)
        } catch {
            DebugLog.log("❌ Error saving sample location: \(error)")
        }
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
        DebugLog.log("🔧 Creating LazyLoadingService...")
        let locationRepository = LocationRepository(context: context)
        DebugLog.log("🔧 LocationRepository created with context: \(context)")
        
        lazyLoadingService = LazyLoadingService<Location, LocationRepository>(
            repository: locationRepository,
            config: .default,
            sortBy: [SortDescriptor(\.name, order: .forward)] // Default sort by name
        )
        DebugLog.log("🔧 LazyLoadingService created: \(lazyLoadingService != nil)")
    }
    
    // MARK: - Performance Monitoring
    
    private func refreshWithPerformanceMonitoring() async {
        let startTime = Date()
        lastLoadTime = startTime
        
        DebugLog.log("🚀 Starting location list refresh at: \(startTime)")
        
        await lazyLoadingService?.refresh()
        
        // Pre-warm the score cache in the background for better performance
        prewarmScoreCache()
        
        let endTime = Date()
        loadDuration = endTime.timeIntervalSince(startTime)
        
        DebugLog.log("✅ Location list refresh completed in: \(String(format: "%.3f", loadDuration)) seconds")
        DebugLog.log("📊 Loaded \(lazyLoadingService?.items.count ?? 0) locations")
        
        if let service = lazyLoadingService {
            let avgScoreCalculationTime = measureAverageScoreCalculationTime(for: service.items)
            DebugLog.log("⚡ Average score calculation time: \(String(format: "%.3f", avgScoreCalculationTime)) seconds")
            let cachedCount = service.items.filter { $0.isScoreCached }.count
            let totalCount = service.items.count
            DebugLog.log("📊 Cache status: \(cachedCount)/\(totalCount) locations have cached scores")
            if cachedCount > 0, let first = service.items.first(where: { $0.isScoreCached }) {
                DebugLog.log("🔍 First cached location: \(first.name) - \(first.cacheInfo)")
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
            DebugLog.log("🔥 Pre-warming score cache for \(service.items.count) locations...")
            
            let startTime = Date()
            
            // Calculate scores in background to populate cache
            for location in service.items {
                _ = location.cachedOverallScore
            }
            
            let endTime = Date()
            let duration = endTime.timeIntervalSince(startTime)
            
            DebugLog.log("✅ Score cache pre-warming completed in \(String(format: "%.3f", duration)) seconds")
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
        
        if clearedCount > 0 {
            DebugLog.log("🧹 Cleared \(clearedCount) old score caches (older than \(maxCacheAge/60) minutes)")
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
            DebugLog.log("❌ Error deleting location: \(error)")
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
            // Left side - Location details
            VStack(alignment: .leading, spacing: 6) {
                // Location name
                Text(location.name)
                    .font(.body)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                
                // Address
                Text(location.address)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                
                // Location type badge
                HStack(spacing: 6) {
                    Image(systemName: location.locationType.type.icon)
                        .font(.caption2)
                    Text(location.locationType.displayName)
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            // Right side - Score gauge
            CompactScoreGauge(
                score: currentScore,
                maxScore: 5.0
            )
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onAppear {
            updateScoreFromCache()
        }
        .onChange(of: location) { _, newLocation in
            if shouldRecalculateScore(for: newLocation) {
                updateScoreFromCache()
            }
        }
    }
    
    private func updateScoreFromCache() {
        currentScore = location.cachedOverallScore
    }
    
    private func shouldRecalculateScore(for newLocation: Location) -> Bool {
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
        case .industrial:
            return .gray
        }
    }
}

#Preview {
    LocationListView()
}
