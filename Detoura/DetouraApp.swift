import SwiftUI

@main
struct DetouraApp: App {
    @StateObject private var authManager = AuthManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authManager)
                .preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var authManager: AuthManager

    var body: some View {
        LandingView()
            .onOpenURL { url in
                // Handle OAuth callback deep link
                Task { try? await authManager.handleOAuthCallback(url: url) }
            }
    }
}
