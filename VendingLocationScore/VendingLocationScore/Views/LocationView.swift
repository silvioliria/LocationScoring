import SwiftUI

// MARK: - Location View
struct LocationView: View {
    let location: Location
    let onDataChanged: () -> Void
    
    @State private var showingEditSheet = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Sticky Location Header
            LocationHeaderView(location: location)
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 5)
            
            // Visual separator
            Divider()
                .padding(.horizontal, 20)
            
            // Scrollable Location Details
            ScrollView {
                VStack(spacing: 20) {
                    // Add top padding for scrollable content
                    Color.clear.frame(height: 10)
                    
                    // Basic Information Section
                    LocationInfoSection(
                        title: "Basic Information",
                        icon: "info.circle",
                        iconColor: .blue
                    ) {
                        VStack(spacing: 16) {
                            LocationInfoRow(
                                title: "Name",
                                value: location.name,
                                icon: "building.2"
                            )
                            
                            LocationInfoRow(
                                title: "Address",
                                value: location.address,
                                icon: "location"
                            )
                            
                            LocationInfoRow(
                                title: "Type",
                                value: location.locationType.type.displayName,
                                icon: location.locationType.type.icon
                            )
                            
                            if !location.comment.isEmpty {
                                LocationInfoRow(
                                    title: "Notes",
                                    value: location.comment,
                                    icon: "note.text"
                                )
                            }
                        }
                    }
                    
                    // Location Details Section
                    LocationInfoSection(
                        title: "Location Details",
                        icon: "map",
                        iconColor: .green
                    ) {
                        VStack(spacing: 16) {
                            LocationInfoRow(
                                title: "Created",
                                value: location.createdAt.formatted(date: .abbreviated, time: .shortened),
                                icon: "calendar.badge.plus"
                            )
                            
                            LocationInfoRow(
                                title: "Last Updated",
                                value: location.updatedAt.formatted(date: .abbreviated, time: .shortened),
                                icon: "calendar.badge.clock"
                            )
                            
                            LocationInfoRow(
                                title: "Status",
                                value: location.isValid ? "Valid" : "Needs Review",
                                icon: location.isValid ? "checkmark.circle" : "exclamationmark.triangle",
                                valueColor: location.isValid ? .green : .orange
                            )
                        }
                    }
                    
                    // Metrics Summary Section
                    LocationInfoSection(
                        title: "Metrics Summary",
                        icon: "chart.bar",
                        iconColor: .purple
                    ) {
                        VStack(spacing: 16) {
                            LocationInfoRow(
                                title: "Overall Score",
                                value: String(format: "%.1f / 5.0", location.calculateOverallScore()),
                                icon: "star.fill",
                                valueColor: .orange
                            )
                            
                            LocationInfoRow(
                                title: "General Metrics",
                                value: "Available",
                                icon: "chart.bar.xaxis"
                            )
                            
                            if let officeMetrics = location.officeMetrics {
                                LocationInfoRow(
                                    title: "Office Metrics",
                                    value: "Available",
                                    icon: "building.2"
                                )
                            }
                            
                            if let hospitalMetrics = location.hospitalMetrics {
                                LocationInfoRow(
                                    title: "Hospital Metrics",
                                    value: "Available",
                                    icon: "heart.text.square"
                                )
                            }
                            
                            if let schoolMetrics = location.schoolMetrics {
                                LocationInfoRow(
                                    title: "School Metrics",
                                    value: "Available",
                                    icon: "book.fill"
                                )
                            }
                            
                            if let residentialMetrics = location.residentialMetrics {
                                LocationInfoRow(
                                    title: "Residential Metrics",
                                    value: "Available",
                                    icon: "building.columns"
                                )
                            }
                        }
                    }
                    
                    // Financial Summary Section
                    LocationInfoSection(
                        title: "Financial Summary",
                        icon: "dollarsign.circle",
                        iconColor: .green
                    ) {
                        VStack(spacing: 16) {
                            if let financials = location.financials {
                                LocationInfoRow(
                                    title: "Commission Rate",
                                    value: String(format: "%.1f%%", financials.commissionPct),
                                    icon: "percent"
                                )
                                
                                LocationInfoRow(
                                    title: "CAPEX",
                                    value: financials.capex?.formatted(.currency(code: "USD")) ?? "Not set",
                                    icon: "dollarsign"
                                )
                                
                                LocationInfoRow(
                                    title: "Monthly Revenue",
                                    value: "Calculated",
                                    icon: "chart.line.uptrend.xyaxis"
                                )
                            } else {
                                LocationInfoRow(
                                    title: "Financials",
                                    value: "Not configured",
                                    icon: "exclamationmark.triangle",
                                    valueColor: .secondary
                                )
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Edit") {
                    showingEditSheet = true
                }
                .foregroundColor(.blue)
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            LocationEditView(location: location, onDataChanged: onDataChanged)
        }
    }
}

// MARK: - Location Header View
struct LocationHeaderView: View {
    let location: Location
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(location.name)
                        .font(.title)
                        .fontWeight(.bold)
                    
                    Text(location.address)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Location Type Badge
                HStack(spacing: 6) {
                    Image(systemName: location.locationType.type.icon)
                        .foregroundColor(.white)
                        .font(.system(size: 14, weight: .medium))
                    
                    Text(location.locationType.type.displayName)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.blue)
                )
            }
            
            // Quick Stats Row
            HStack(spacing: 20) {
                QuickStatView(
                    title: "Score",
                    value: String(format: "%.1f", location.calculateOverallScore()),
                    icon: "star.fill",
                    color: .orange
                )
                
                QuickStatView(
                    title: "Metrics",
                    value: "Available",
                    icon: "chart.bar.xaxis",
                    color: .blue
                )
                
                QuickStatView(
                    title: "Status",
                    value: location.isValid ? "Valid" : "Review",
                    icon: location.isValid ? "checkmark.circle" : "exclamationmark.triangle",
                    color: location.isValid ? .green : .orange
                )
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
        )
    }
}

// MARK: - Quick Stat View
struct QuickStatView: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.title2)
            
            Text(value)
                .font(.headline)
                .fontWeight(.semibold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Location Info Section
struct LocationInfoSection<Content: View>: View {
    let title: String
    let icon: String
    let iconColor: Color
    let content: Content
    
    init(
        title: String,
        icon: String,
        iconColor: Color,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.icon = icon
        self.iconColor = iconColor
        self.content = content()
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Section Header
            HStack {
                Image(systemName: icon)
                    .foregroundColor(iconColor)
                    .font(.title2)
                    .frame(width: 24)
                
                Text(title)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(
                Color(.systemBackground)
                    .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
            )
            
            // Section Content
            content
                .padding(20)
                .background(Color(.systemBackground))
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 1, x: 0, y: 1)
    }
}

// MARK: - Location Info Row
struct LocationInfoRow: View {
    let title: String
    let value: String
    let icon: String
    var valueColor: Color = .primary
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.secondary)
                .font(.system(size: 16, weight: .medium))
                .frame(width: 20)
            
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Spacer()
            
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(valueColor)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Location Edit View (Placeholder)
struct LocationEditView: View {
    let location: Location
    let onDataChanged: () -> Void
    
    var body: some View {
        NavigationStack {
            VStack {
                Text("Location Edit View")
                    .font(.title)
                    .padding()
                
                Text("This view will be implemented in the future to allow editing of location information.")
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding()
                
                Spacer()
            }
            .navigationTitle("Edit Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        // Dismiss sheet
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        onDataChanged()
                        // Dismiss sheet
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - Preview
struct LocationView_Previews: PreviewProvider {
    static var previews: some View {
        let locationType = LocationType(type: .office)
        let location = Location(name: "Sample Office", address: "123 Main St", comment: "Test location", locationType: locationType)
        
        // Set up the location
        location.generalMetrics = GeneralMetrics()
        location.financials = Financials()
        
        return LocationView(location: location, onDataChanged: {})
    }
}
