import SwiftUI
import MapKit
import CoreLocation

// MARK: - Address Suggestion Model
struct AddressSuggestion: Identifiable, Hashable, Equatable {
    let id = UUID()
    let title: String
    let subtitle: String
    let coordinate: CLLocationCoordinate2D?
    
    var fullAddress: String {
        if subtitle.isEmpty {
            return title
        } else {
            // Check if title is already included in subtitle to avoid duplication
            // This handles cases where the title (e.g., "46 Agnes St") is already part of the subtitle
            let titleWords = title.components(separatedBy: " ").filter { !$0.isEmpty }
            let subtitleWords = subtitle.components(separatedBy: " ").filter { !$0.isEmpty }
            
            // If the first few words of subtitle contain the title, use subtitle only
            if subtitleWords.count >= titleWords.count {
                let firstWords = Array(subtitleWords.prefix(titleWords.count)).joined(separator: " ")
                if firstWords.lowercased() == title.lowercased() {
                    return subtitle
                }
            }
            
            return "\(title), \(subtitle)"
        }
    }
    
    // Custom equality implementation
    static func == (lhs: AddressSuggestion, rhs: AddressSuggestion) -> Bool {
        return lhs.title == rhs.title && lhs.subtitle == rhs.subtitle
    }
    
    // Custom hash implementation
    func hash(into hasher: inout Hasher) {
        hasher.combine(title)
        hasher.combine(subtitle)
    }
}

struct AddressAutocompleteView: View {
    @Binding var address: String
    @State private var searchText = ""
    @State private var searchResults: [AddressSuggestion] = []
    @State private var isSearching = false
    @State private var showSuggestions = false
    @State private var selectedResult: AddressSuggestion?
    @State private var validationResult: AddressValidationResult?
    @State private var isGeocoding = false
    
    let placeholder: String
    let onAddressSelected: ((String, CLLocationCoordinate2D?) -> Void)?
    let showValidation: Bool
    
    init(
        address: Binding<String>,
        placeholder: String = "Enter address",
        showValidation: Bool = true,
        onAddressSelected: ((String, CLLocationCoordinate2D?) -> Void)? = nil
    ) {
        self._address = address
        self.placeholder = placeholder
        self.showValidation = showValidation
        self.onAddressSelected = onAddressSelected
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Address Input Field
            HStack {
                TextField(placeholder, text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: searchText) { _, newValue in
                        address = newValue
                        performSearch(query: newValue)
                    }
                    .onTapGesture {
                        showSuggestions = true
                    }
                
                if !searchText.isEmpty {
                    Button(action: clearSearch) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            // Search Suggestions
            if showSuggestions && !searchResults.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(searchResults.prefix(5)) { result in
                        AddressSuggestionRow(
                            suggestion: result,
                            onTap: {
                                selectAddress(result)
                            }
                        )
                    }
                }
                .background(Color(.systemBackground))
                .cornerRadius(8)
                .shadow(radius: 2)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color(.systemGray4), lineWidth: 1)
                )
            }
            
            // Loading Indicator
            if isSearching {
                HStack {
                    ProgressView()
                        .scaleEffect(0.8)
                    Text("Searching addresses...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Validation Results
            if showValidation, let validation = validationResult {
                if !validation.isValid, let error = validation.error {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                            .font(.caption)
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                } else if let warning = validation.warning {
                    HStack {
                        Image(systemName: "exclamationmark.triangle")
                            .foregroundColor(.orange)
                            .font(.caption)
                        Text(warning)
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                } else if validation.isValid {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.caption)
                        Text("Address verified")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                }
            }
            
            // Geocoding Indicator
            if isGeocoding {
                HStack {
                    ProgressView()
                        .scaleEffect(0.8)
                    Text("Verifying address...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .onAppear {
            searchText = address
        }
    }
    
    // MARK: - Search Methods
    
    private func performSearch(query: String) {
        guard !query.isEmpty, query.count > 2 else {
            searchResults = []
            showSuggestions = false
            return
        }
        
        isSearching = true
        
        let searchRequest = MKLocalSearch.Request()
        searchRequest.naturalLanguageQuery = query
        searchRequest.resultTypes = [.address, .pointOfInterest]
        
        let search = MKLocalSearch(request: searchRequest)
        search.start { response, error in
            DispatchQueue.main.async {
                isSearching = false
                
                if let error = error {
                    DebugLog.log("Address search error: \(error.localizedDescription)")
                    searchResults = []
                } else {
                    searchResults = response?.mapItems.compactMap { item in
                        AddressSuggestion(
                            title: item.name ?? "Unknown",
                            subtitle: formatAddress(from: item.placemark),
                            coordinate: item.placemark.coordinate
                        )
                    } ?? []
                }
                
                showSuggestions = !searchResults.isEmpty
            }
        }
    }
    
    private func formatAddress(from placemark: CLPlacemark) -> String {
        var addressComponents: [String] = []
        
        // Build street address (number + name)
        var streetAddress = ""
        if let streetNumber = placemark.subThoroughfare {
            streetAddress = streetNumber
        }
        if let streetName = placemark.thoroughfare {
            if !streetAddress.isEmpty {
                streetAddress += " \(streetName)"
            } else {
                streetAddress = streetName
            }
        }
        
        // Add street address if we have it
        if !streetAddress.isEmpty {
            addressComponents.append(streetAddress)
        }
        
        // Add city
        if let city = placemark.locality {
            addressComponents.append(city)
        }
        
        // Add state/province
        if let state = placemark.administrativeArea {
            addressComponents.append(state)
        }
        
        // Add postal code
        if let zipCode = placemark.postalCode {
            addressComponents.append(zipCode)
        }
        
        return addressComponents.joined(separator: ", ")
    }
    
    private func selectAddress(_ result: AddressSuggestion) {
        let fullAddress = result.fullAddress
        searchText = fullAddress
        address = fullAddress
        showSuggestions = false
        selectedResult = result
        
        // Validate the selected address
        if showValidation {
            validateSelectedAddress(fullAddress)
        }
        
        onAddressSelected?(fullAddress, result.coordinate)
    }
    
    private func validateSelectedAddress(_ address: String) {
        isGeocoding = true
        
        Task {
            let validation = await AddressValidationService.shared.geocodeAddress(address)
            
            await MainActor.run {
                isGeocoding = false
                
                if validation.isValid {
                    validationResult = AddressValidationResult(
                        isValid: true,
                        error: nil,
                        warning: nil,
                        confidence: validation.confidence
                    )
                } else {
                    validationResult = AddressValidationResult(
                        isValid: false,
                        error: validation.error,
                        warning: nil,
                        confidence: validation.confidence
                    )
                }
            }
        }
    }
    
    private func clearSearch() {
        searchText = ""
        address = ""
        searchResults = []
        showSuggestions = false
        selectedResult = nil
    }
}

// MARK: - Address Suggestion Row

struct AddressSuggestionRow: View {
    let suggestion: AddressSuggestion
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 4) {
                Text(suggestion.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.leading)
                
                if !suggestion.subtitle.isEmpty {
                    Text(suggestion.subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Preview

struct AddressAutocompleteView_Previews: PreviewProvider {
    @State static private var sampleAddress = ""
    
    static var previews: some View {
        VStack(spacing: 20) {
            AddressAutocompleteView(
                address: $sampleAddress,
                placeholder: "Enter your address"
            ) { selectedAddress, coordinates in
                DebugLog.log("Selected: \(selectedAddress)")
                if let coords = coordinates {
                    DebugLog.log("Coordinates: \(coords.latitude), \(coords.longitude)")
                }
            }
            
            Text("Selected Address: \(sampleAddress)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
    }
}
