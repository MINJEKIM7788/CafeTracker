import SwiftUI

@main
struct CafeTrackerApp: App {
    @StateObject private var store = CafeStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
