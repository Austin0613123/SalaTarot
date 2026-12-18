import SwiftUI

@main
struct RiderWaiteTarotApp: App {
    @StateObject private var storage = ReadingStorage.shared
    @StateObject private var profileStore = UserProfileStore.shared

    var body: some Scene {
        WindowGroup {
            Group {
                if profileStore.hasEnteredApp {
                    HomeView()
                        .transition(.opacity)
                } else {
                    WelcomeLoginView()
                        .transition(.opacity)
                }
            }
            .environmentObject(storage)
            .environmentObject(profileStore)
            .preferredColorScheme(.light)
            .animation(.easeInOut(duration: 0.3), value: profileStore.hasEnteredApp)
        }
    }
}
