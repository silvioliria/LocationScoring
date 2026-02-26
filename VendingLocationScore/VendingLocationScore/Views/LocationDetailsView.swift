import SwiftUI
import SwiftData

struct LocationDetailsView: View {
    let location: Location
    let onDataChanged: () -> Void

    @State private var showingEditSheet = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                LocationInfoCard(location: location)
                LocationMapCard(location: location)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 20)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Location Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Edit") {
                    showingEditSheet = true
                }
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            LocationEditView(location: location, onDataChanged: onDataChanged)
        }
    }
}
