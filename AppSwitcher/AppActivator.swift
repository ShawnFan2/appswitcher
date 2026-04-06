import AppKit

enum AppActivator {
    static func activate(bundleID: String, appPath: String) {
        // If already running, bring to front
        if let running = NSWorkspace.shared.runningApplications
            .first(where: { $0.bundleIdentifier == bundleID }) {
            running.activate(options: .activateIgnoringOtherApps)
            return
        }
        // Otherwise launch it
        let url = URL(fileURLWithPath: appPath)
        guard FileManager.default.fileExists(atPath: appPath) else { return }
        let config = NSWorkspace.OpenConfiguration()
        NSWorkspace.shared.openApplication(at: url, configuration: config)
    }
}
