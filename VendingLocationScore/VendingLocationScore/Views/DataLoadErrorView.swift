import SwiftUI

/// Shown when the app cannot create the data store. User sees a clear message before the app terminates.
struct DataLoadErrorView: View {
    let error: Error

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 60))
                .foregroundColor(.orange)
            Text("Unable to load data")
                .font(.title2)
                .fontWeight(.semibold)
            Text("Please restart the app. If the problem continues, reinstall the app or contact support.")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
        .onAppear {
            // After showing the message, terminate so the app does not hang in a broken state
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                fatalError("Could not create ModelContainer: \(error.localizedDescription)")
            }
        }
    }
}
