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
                    
                    
                    // Location Map Section
                    LocationMapCard(location: location)
                    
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
                .accessibilityIdentifier("location_edit")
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
        CardContainer {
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
                        value: "Active",
                        icon: "checkmark.circle",
                        color: .green
                    )
                }
            }
        }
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
        VStack(alignment: .leading, spacing: 14) {
            // Section header — gradient badge matching Financials tile
            HStack(spacing: 10) {
                ZStack {
                    LinearGradient(
                        gradient: Gradient(colors: [iconColor, iconColor.opacity(0.72)]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .frame(width: 34, height: 34)

                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                }

                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)

            // Section Content
            content
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
        }
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.systemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(iconColor.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: iconColor.opacity(0.07), radius: 10, x: 0, y: 3)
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

// MARK: - Location Edit View
struct LocationEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    let location: Location
    let onDataChanged: () -> Void
    
    // Use computed property to get a fresh data service instance with current context
    private var dataService: any DataManagementService {
        let service = DataManagementServiceFactory.createDataManagementService()
        if let localDataService = service as? LocalDataService {
            localDataService.setContext(modelContext)
        }
        return service
    }
    
    // Form data - initialized with current location values
    @State private var name: String
    @State private var address: String
    @State private var comment: String
    @State private var selectedLocationType: LocationTypeEnum
    
    // UI states
    @State private var isSaving = false
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var hasChanges = false
    
    // Validation states
    @State private var nameError: String?
    @State private var addressError: String?
    
    init(location: Location, onDataChanged: @escaping () -> Void) {
        self.location = location
        self.onDataChanged = onDataChanged
        
        // Initialize form data with current location values
        self._name = State(initialValue: location.name)
        self._address = State(initialValue: location.address)
        self._comment = State(initialValue: location.comment)
        self._selectedLocationType = State(initialValue: location.locationType.type)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Edit Location")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        Text("Update the location information below")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    
                    // Form Fields
                    VStack(spacing: 20) {
                        // Location Name
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Location Name")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            TextField("Enter location name", text: $name)
                                .textFieldStyle(.roundedBorder)
                                .onChange(of: name) { validateName() }
                            
                            if let nameError = nameError {
                                Text(nameError)
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }
                        
                        // Address
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Address")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            AddressAutocompleteView(
                                address: $address,
                                placeholder: "Enter full address"
                            ) { selectedAddress, coordinates in
                                // Optional: Store coordinates for future use
                                if let coords = coordinates {
                                    DebugLog.log("Selected address coordinates: \(coords.latitude), \(coords.longitude)")
                                }
                                validateAddress()
                            }
                            
                            if let addressError = addressError {
                                Text(addressError)
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }
                        
                        // Location Type
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Location Type")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            LazyVGrid(columns: [
                                GridItem(.flexible()),
                                GridItem(.flexible())
                            ], spacing: 12) {
                                ForEach(LocationTypeEnum.allCases, id: \.self) { locationType in
                                    LocationTypeSelectionCard(
                                        locationType: locationType,
                                        isSelected: selectedLocationType == locationType,
                                        onTap: {
                                            selectedLocationType = locationType
                                            checkForChanges()
                                        }
                                    )
                                    .accessibilityIdentifier("type_\(locationType.rawValue)")
                                }
                            }
                        }
                        
                        // Additional Notes
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Additional Notes (Optional)")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            TextField("Add context or notes", text: $comment, axis: .vertical)
                                .textFieldStyle(.roundedBorder)
                                .lineLimit(3...6)
                                .onChange(of: comment) { checkForChanges() }
                        }
                    }
                    .padding(.horizontal)
                    
                    // Current Values Summary
                    if hasChanges {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Changes Summary")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                if name != location.name {
                                    ChangeSummaryRow(
                                        label: "Name",
                                        oldValue: location.name,
                                        newValue: name
                                    )
                                }
                                
                                if address != location.address {
                                    ChangeSummaryRow(
                                        label: "Address",
                                        oldValue: location.address,
                                        newValue: address
                                    )
                                }
                                
                                if selectedLocationType != location.locationType.type {
                                    ChangeSummaryRow(
                                        label: "Type",
                                        oldValue: location.locationType.displayName,
                                        newValue: selectedLocationType.displayName
                                    )
                                }
                                
                                if comment != location.comment {
                                    ChangeSummaryRow(
                                        label: "Notes",
                                        oldValue: location.comment.isEmpty ? "None" : location.comment,
                                        newValue: comment.isEmpty ? "None" : comment
                                    )
                                }
                            }
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                        }
                        .padding(.horizontal)
                    }
                    
                    Spacer(minLength: 100)
                }
            }
            .navigationTitle("Edit Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        Task {
                            await saveLocation()
                        }
                    }
                    .fontWeight(.semibold)
                    .accessibilityIdentifier("edit_save")
                    .disabled(!hasChanges || isSaving || !isFormValid)
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
            .onAppear {
                // Clean the address when the view appears
                address = cleanAddress(address)
                checkForChanges()
            }
            .overlay {
                if isSaving {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                    
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.2)
                        
                        Text("Saving changes...")
                            .font(.headline)
                            .foregroundColor(.white)
                    }
                    .padding()
                    .background(Color.black.opacity(0.8))
                    .cornerRadius(12)
                }
            }
        }
        .onAppear {
            checkForChanges()
        }
    }
    
    // MARK: - Validation Methods
    
    private func validateName() {
        nameError = nil
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            nameError = "Location name is required"
        } else if name.count < 2 {
            nameError = "Location name must be at least 2 characters"
        } else if name.count > 100 {
            nameError = "Location name must be less than 100 characters"
        }
        checkForChanges()
    }
    
    private func validateAddress() {
        addressError = nil
        if address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            addressError = "Address is required"
        } else if address.count < 5 {
            addressError = "Address must be at least 5 characters"
        } else if address.count > 200 {
            addressError = "Address must be less than 200 characters"
        }
        checkForChanges()
    }
    
    private var isFormValid: Bool {
        return nameError == nil && addressError == nil &&
               !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               !address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private func checkForChanges() {
        let cleanedOriginalAddress = cleanAddress(location.address)
        hasChanges = name != location.name ||
                    address != cleanedOriginalAddress ||
                    selectedLocationType != location.locationType.type ||
                    comment != location.comment
    }
    
    // MARK: - Helper Methods
    
    private func cleanAddress(_ address: String) -> String {
        // Split the address by commas to identify components
        let components = address.components(separatedBy: ", ").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        
        // Check for duplicated street number and name at the beginning
        if components.count >= 2 {
            let firstComponent = components[0]
            let secondComponent = components[1]
            
            // Check if the first component is a street address (contains number and street name)
            // and if the second component starts with the same street number
            if let firstSpaceIndex = firstComponent.firstIndex(of: " "),
               let secondSpaceIndex = secondComponent.firstIndex(of: " ") {
                let firstNumber = String(firstComponent[..<firstSpaceIndex])
                let secondNumber = String(secondComponent[..<secondSpaceIndex])
                
                // If the numbers match, remove the duplicate
                if firstNumber == secondNumber && firstComponent == secondComponent {
                    // Remove the first duplicate component
                    return components.dropFirst().joined(separator: ", ")
                }
            }
        }
        
        return address
    }
    
    // MARK: - Save Method
    
    private func saveLocation() async {
        isSaving = true
        
        do {
            // Update the location with new values
            location.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
            location.address = cleanAddress(address.trimmingCharacters(in: .whitespacesAndNewlines))
            location.comment = comment.trimmingCharacters(in: .whitespacesAndNewlines)
            location.updatedAt = Date()
            
            // Update location type if changed
            if selectedLocationType != location.locationType.type {
                location.locationType = LocationType(type: selectedLocationType)
            }
            
            // Save using data service
            try await dataService.updateLocation(location)
            
            await MainActor.run { HapticHelper.saveSuccess() }
            
            // Notify parent view
            onDataChanged()
            
            // Dismiss the view
            dismiss()
            
        } catch {
            await MainActor.run {
                errorMessage = "Failed to save location: \(error.localizedDescription)"
                showError = true
            }
        }
        
        await MainActor.run {
            isSaving = false
        }
    }
}

// MARK: - Supporting Views

struct LocationTypeSelectionCard: View {
    let locationType: LocationTypeEnum
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                Image(systemName: locationType.icon)
                    .font(.title2)
                    .foregroundColor(isSelected ? .white : .accentColor)
                
                Text(locationType.displayName)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(isSelected ? .white : .primary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, 8)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.accentColor : Color(.systemGray6))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.accentColor : Color(.systemGray4), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct ChangeSummaryRow: View {
    let label: String
    let oldValue: String
    let newValue: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
            
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("From:")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(oldValue)
                        .font(.caption)
                        .foregroundColor(.red)
                        .strikethrough()
                }
                
                Spacer()
                
                Image(systemName: "arrow.right")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("To:")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(newValue)
                        .font(.caption)
                        .foregroundColor(.green)
                        .fontWeight(.medium)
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

