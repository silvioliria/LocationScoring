import Foundation
import MapKit
import CoreLocation

/// Service for validating and geocoding addresses
@MainActor
class AddressValidationService: ObservableObject {
    static let shared = AddressValidationService()
    
    private init() {}
    
    /// Validates an address string and provides detailed feedback
    func validateAddress(_ address: String) -> AddressValidationResult {
        let trimmedAddress = address.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Basic validation
        if trimmedAddress.isEmpty {
            return AddressValidationResult(
                isValid: false,
                error: "Address is required",
                warning: nil,
                confidence: 0.0
            )
        }
        
        if trimmedAddress.count < 5 {
            return AddressValidationResult(
                isValid: false,
                error: "Address must be at least 5 characters",
                warning: nil,
                confidence: 0.0
            )
        }
        
        if trimmedAddress.count > 200 {
            return AddressValidationResult(
                isValid: false,
                error: "Address must be less than 200 characters",
                warning: nil,
                confidence: 0.0
            )
        }
        
        // Check for basic address components
        let hasNumbers = trimmedAddress.rangeOfCharacter(from: .decimalDigits) != nil
        let hasLetters = trimmedAddress.rangeOfCharacter(from: .letters) != nil
        
        if !hasNumbers {
            return AddressValidationResult(
                isValid: false,
                error: "Address should include a street number",
                warning: nil,
                confidence: 0.0
            )
        }
        
        if !hasLetters {
            return AddressValidationResult(
                isValid: false,
                error: "Address should include street name",
                warning: nil,
                confidence: 0.0
            )
        }
        
        // Basic validation passed
        return AddressValidationResult(
            isValid: true,
            error: nil,
            warning: nil,
            confidence: 0.7
        )
    }
    
    /// Geocodes an address to verify it exists and get coordinates
    func geocodeAddress(_ address: String) async -> GeocodingResult {
        let trimmedAddress = address.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // First validate the address format
        let validation = validateAddress(trimmedAddress)
        if !validation.isValid {
            return GeocodingResult(
                isValid: false,
                coordinate: nil,
                formattedAddress: nil,
                error: validation.error,
                confidence: 0.0
            )
        }
        
        let geocoder = CLGeocoder()
        
        do {
            let placemarks = try await geocoder.geocodeAddressString(trimmedAddress)
            
            guard let placemark = placemarks.first else {
                return GeocodingResult(
                    isValid: false,
                    coordinate: nil,
                    formattedAddress: nil,
                    error: "Address not found",
                    confidence: 0.0
                )
            }
            
            let coordinate = placemark.location?.coordinate
            let formattedAddress = formatAddress(from: placemark)
            
            return GeocodingResult(
                isValid: true,
                coordinate: coordinate,
                formattedAddress: formattedAddress,
                error: nil,
                confidence: 0.9
            )
            
        } catch {
            return GeocodingResult(
                isValid: false,
                coordinate: nil,
                formattedAddress: nil,
                error: "Unable to verify address: \(error.localizedDescription)",
                confidence: 0.0
            )
        }
    }
    
    /// Formats an address from a CLPlacemark
    private func formatAddress(from placemark: CLPlacemark) -> String {
        var addressComponents: [String] = []
        
        if let streetNumber = placemark.subThoroughfare {
            addressComponents.append(streetNumber)
        }
        
        if let streetName = placemark.thoroughfare {
            addressComponents.append(streetName)
        }
        
        if let city = placemark.locality {
            addressComponents.append(city)
        }
        
        if let state = placemark.administrativeArea {
            addressComponents.append(state)
        }
        
        if let zipCode = placemark.postalCode {
            addressComponents.append(zipCode)
        }
        
        if let country = placemark.country {
            addressComponents.append(country)
        }
        
        return addressComponents.joined(separator: ", ")
    }
    
    /// Suggests address improvements based on geocoding
    func suggestAddressImprovements(_ address: String) async -> AddressSuggestionResult {
        let geocodingResult = await geocodeAddress(address)
        
        if geocodingResult.isValid {
            return AddressSuggestionResult(
                hasImprovements: false,
                suggestedAddress: nil,
                improvements: []
            )
        }
        
        // Try to find similar addresses
        let searchRequest = MKLocalSearch.Request()
        searchRequest.naturalLanguageQuery = address
        searchRequest.resultTypes = [.address]
        
        let search = MKLocalSearch(request: searchRequest)
        
        do {
            let response = try await search.start()
            let suggestions = response.mapItems.prefix(3).map { item in
                formatAddress(from: item.placemark)
            }
            
            return AddressSuggestionResult(
                hasImprovements: !suggestions.isEmpty,
                suggestedAddress: suggestions.first,
                improvements: Array(suggestions)
            )
            
        } catch {
            return AddressSuggestionResult(
                hasImprovements: false,
                suggestedAddress: nil,
                improvements: []
            )
        }
    }
}

// MARK: - Result Models

struct AddressValidationResult {
    let isValid: Bool
    let error: String?
    let warning: String?
    let confidence: Double
}

struct GeocodingResult {
    let isValid: Bool
    let coordinate: CLLocationCoordinate2D?
    let formattedAddress: String?
    let error: String?
    let confidence: Double
}

struct AddressSuggestionResult {
    let hasImprovements: Bool
    let suggestedAddress: String?
    let improvements: [String]
}
