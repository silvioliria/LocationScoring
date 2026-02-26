import SwiftUI
import SwiftData

struct ContentView: View {
    @StateObject private var authService: AuthenticationService
    @StateObject private var sharedContext = SharedModelContext.shared
    
    init() {
        self._authService = StateObject(wrappedValue: AuthenticationService())
    }
    
    var body: some View {
        Group {
            if authService.isAuthenticated {
                AuthenticatedView(authService: authService)
            } else {
                LoginView(authService: authService)
            }
        }
        .onAppear {
            authService.checkAuthenticationState()
            if let start = AppConfig.launchStartTime, AppConfig.isDebugMode {
                let elapsed = Date().timeIntervalSince(start)
                if elapsed > 1.5 {
                    DebugLog.log("⚠️ Launch time exceeded 1.5s: \(String(format: "%.2f", elapsed))s")
                }
            }
        }
        .environmentObject(sharedContext)
    }
}
