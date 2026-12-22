import SwiftUI

@main
struct FakareApp: App {
    @StateObject private var browser = BrowserStore()

    var body: some Scene {
        WindowGroup {
            BrowserRootView()
                .environmentObject(browser)
                .preferredColorScheme(nil) // follow system automatically
        }
    }
}
