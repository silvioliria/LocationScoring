import SwiftUI
import MapKit

struct LocationMapCard: View {
    let location: Location
    @State private var region: MKCoordinateRegion
    @State private var coordinate: CLLocationCoordinate2D?
    
    init(location: Location) {
        self.location = location
        
        // Initialize with a default region (will be updated when coordinates are available)
        self._region = State(initialValue: MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194), // San Francisco default
            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        ))
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Image(systemName: "map")
                    .foregroundColor(.blue)
                    .font(.title2)
                
                Text("Location Map")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                if coordinate != nil {
                    Button("Open in Maps") {
                        openInMaps()
                    }
                    .font(.caption)
                    .foregroundColor(.blue)
                }
            }
            
            // Map or Placeholder
            if let coordinate = coordinate {
                Map(coordinateRegion: $region, annotationItems: [MapAnnotation(coordinate: coordinate, title: location.name)]) { annotation in
                    MapPin(coordinate: annotation.coordinate, tint: .red)
                }
                .frame(height: 200)
                .cornerRadius(12)
                .onAppear {
                    updateRegion(for: coordinate)
                }
            } else {
                // Placeholder when no coordinates are available
                VStack(spacing: 12) {
                    Image(systemName: "map")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    
                    Text("Map Unavailable")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    Text("Address coordinates not available")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(height: 200)
                .frame(maxWidth: .infinity)
                .background(Color(.systemGray6))
                .cornerRadius(12)
            }
            
            // Address Info
            VStack(alignment: .leading, spacing: 4) {
                Text("Address")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(location.address)
                    .font(.subheadline)
                    .foregroundColor(.primary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        .onAppear {
            geocodeAddress()
        }
    }
    
    // MARK: - Geocoding
    
    private func geocodeAddress() {
        let geocoder = CLGeocoder()
        
        geocoder.geocodeAddressString(location.address) { placemarks, error in
            DispatchQueue.main.async {
                if let placemark = placemarks?.first,
                   let coordinate = placemark.location?.coordinate {
                    self.coordinate = coordinate
                    updateRegion(for: coordinate)
                } else {
                    print("Geocoding failed for address: \(location.address)")
                    print("Error: \(error?.localizedDescription ?? "Unknown error")")
                }
            }
        }
    }
    
    private func updateRegion(for coordinate: CLLocationCoordinate2D) {
        region = MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        )
    }
    
    private func openInMaps() {
        guard let coordinate = coordinate else { return }
        
        let placemark = MKPlacemark(coordinate: coordinate)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = location.name
        
        mapItem.openInMaps(launchOptions: [
            MKLaunchOptionsMapTypeKey: MKMapType.standard.rawValue,
            MKLaunchOptionsShowsTrafficKey: false
        ])
    }
}

// MARK: - Map Annotation Model

struct MapAnnotation: Identifiable {
    let id = UUID()
    let coordinate: CLLocationCoordinate2D
    let title: String
}

// MARK: - Preview

struct LocationMapCard_Previews: PreviewProvider {
    static var previews: some View {
        let locationType = LocationType(type: .office)
        let location = Location(
            name: "Sample Office",
            address: "1 Apple Park Way, Cupertino, CA 95014",
            comment: "Test location",
            locationType: locationType
        )
        
        return LocationMapCard(location: location)
            .padding()
    }
}
