import SwiftUI
import SwiftData

struct UserProfileView: View {
    @ObservedObject var authService: AuthenticationService
    @Environment(\.dismiss) private var dismiss
    @State private var showSignOutConfirm = false
    
    var body: some View {
        NavigationStack {
            Form {
                // Profile Header Section
                Section {
                    HStack {
                        Spacer()
                        VStack(spacing: 12) {
                            if let urlString = authService.currentUser?.profileImageURL,
                               let url = URL(string: urlString) {
                                AsyncImage(url: url) { phase in
                                    switch phase {
                                    case .empty:
                                        ProgressView()
                                            .frame(width: 100, height: 100)
                                    case .success(let image):
                                        image
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 100, height: 100)
                                            .clipShape(Circle())
                                            .overlay(Circle().stroke(.blue, lineWidth: 3))
                                            .transition(.opacity.combined(with: .scale))
                                    case .failure:
                                        Image(systemName: "person.crop.circle.fill")
                                            .resizable()
                                            .scaledToFit()
                                            .foregroundStyle(.gray)
                                            .frame(width: 100, height: 100)
                                    @unknown default:
                                        EmptyView()
                                    }
                                }
                                .accessibilityLabel("Profile picture")
                            } else {
                                Image(systemName: "person.crop.circle.fill")
                                    .resizable()
                                    .scaledToFit()
                                    .foregroundStyle(.blue)
                                    .frame(width: 100, height: 100)
                                    .accessibilityLabel("Default profile picture")
                            }
                            
                            Text(authService.currentUser?.name ?? String(localized: "Unknown User"))
                                .font(.title)
                                .fontWeight(.bold)
                                .multilineTextAlignment(.center)
                            
                            if let email = authService.currentUser?.email, !email.isEmpty {
                                Text(email)
                                    .font(.body)
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                                    .multilineTextAlignment(.center)
                                    .accessibilityLabel("Email \(email)")
                            }
                        }
                        Spacer()
                    }
                    .listRowInsets(EdgeInsets(top: 12, leading: 0, bottom: 12, trailing: 0))
                }
                
                // User Details Section
                Section {
                    LabeledContent(String(localized: "Name")) {
                        Text(authService.currentUser?.name ?? String(localized: "N/A")).textSelection(.enabled)
                    }
                    LabeledContent(String(localized: "Email")) {
                        Text(authService.currentUser?.email ?? String(localized: "N/A")).textSelection(.enabled)
                    }
                    LabeledContent(String(localized: "Phone")) {
                        Text(authService.currentUser?.phone ?? String(localized: "Not provided")).textSelection(.enabled)
                    }
                    LabeledContent(String(localized: "Member Since")) {
                        Text(formatDate(authService.currentUser?.createdAt))
                    }
                    LabeledContent(String(localized: "Last Login")) {
                        Text(formatDate(authService.currentUser?.lastLoginDate))
                    }
                }
                
                // Sign Out Section
                Section {
                    Button(String(localized: "Sign Out"), role: .destructive) {
                        showSignOutConfirm = true
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .tint(.red)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .accessibilityHint("Signs out of your account")
                }
            }
            .navigationTitle(String(localized: "Profile"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "Done")) {
                        dismiss()
                    }
                }
            }
            .confirmationDialog(String(localized: "Are you sure you want to sign out?"), isPresented: $showSignOutConfirm, titleVisibility: .visible) {
                Button(String(localized: "Sign Out"), role: .destructive) {
                    authService.signOut()
                    dismiss()
                }
                Button(String(localized: "Cancel"), role: .cancel) { }
            }
        }
    }
    
    private func formatDate(_ date: Date?) -> String {
        guard let date else { return String(localized: "N/A") }
        return date.formatted(date: .abbreviated, time: .shortened)
    }
}

#Preview {
    let authService = AuthenticationService()
    
    // Create a sample user for preview
    let user = User(id: "123", name: "John Doe", email: "john@example.com", phone: "+1-555-0123")
    
    UserProfileView(authService: authService)
        .onAppear {
            authService.currentUser = user
            authService.isAuthenticated = true
        }
}
