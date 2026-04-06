import SwiftUI

@main
struct AppSwitcherApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // Settings scene provides the standard macOS preferences window lifecycle.
        // The actual window is created by AppDelegate using NSHostingController for
        // full control over title, size, and environment objects.
        Settings {
            EmptyView()
        }
    }
}
