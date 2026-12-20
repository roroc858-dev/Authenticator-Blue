import SwiftUI

@main
struct AuthenticatorBlueApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView()
                .preferredColorScheme(.dark)
        }
    }
}
