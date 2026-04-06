import AppKit
import Combine
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Install Carbon event handler and register saved hotkeys
        HotkeyManager.shared.install()
        HotkeyManager.shared.registerAll(BindingStore.shared.bindings)

        // Re-register whenever bindings change
        BindingStore.shared.$bindings
            .sink { HotkeyManager.shared.registerAll($0) }
            .store(in: &cancellables)

        // Set up menu bar icon
        if BindingStore.shared.showMenuBarIcon {
            setupStatusItem()
        }

        // Observe show/hide menu bar icon setting
        NotificationCenter.default.publisher(for: .menuBarIconVisibilityChanged)
            .compactMap { $0.object as? Bool }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] visible in
                if visible {
                    self?.setupStatusItem()
                } else {
                    self?.statusItem = nil
                }
            }
            .store(in: &cancellables)
    }

    // Keep app alive when all windows are closed (menu bar app)
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    // Clicking the Dock icon when no windows are open → open settings
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { openSettings() }
        return true
    }

    // MARK: - Status Item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "keyboard.fill",
                                   accessibilityDescription: "App Switcher")
            button.image?.isTemplate = true
        }
        buildMenu()
    }

    private func buildMenu() {
        let menu = NSMenu()

        let openItem = NSMenuItem(title: "打开设置…", action: #selector(openSettings), keyEquivalent: ",")
        openItem.target = self
        menu.addItem(openItem)

        menu.addItem(.separator())

        let loginItem = NSMenuItem(title: "开机自启动",
                                   action: #selector(toggleLoginItem),
                                   keyEquivalent: "")
        loginItem.target = self
        loginItem.state = LoginItemManager.shared.isEnabled ? .on : .off
        menu.addItem(loginItem)

        let hideItem = NSMenuItem(title: "隐藏菜单栏图标",
                                  action: #selector(hideMenuBarIcon),
                                  keyEquivalent: "")
        hideItem.target = self
        menu.addItem(hideItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "退出 App Switcher",
                                  action: #selector(NSApplication.terminate(_:)),
                                  keyEquivalent: "q")
        menu.addItem(quitItem)

        statusItem?.menu = menu
    }

    // MARK: - Actions

    @objc func openSettings() {
        if settingsWindow == nil {
            let content = SettingsView()
                .environmentObject(BindingStore.shared)
                .environmentObject(LoginItemManager.shared)
            let hosting = NSHostingController(rootView: content)
            let win = NSWindow(contentViewController: hosting)
            win.title = "App Switcher 设置"
            win.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            win.setContentSize(NSSize(width: 540, height: 440))
            win.center()
            win.isReleasedWhenClosed = false
            settingsWindow = win
        }
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func toggleLoginItem() {
        LoginItemManager.shared.setEnabled(!LoginItemManager.shared.isEnabled)
        buildMenu()
    }

    @objc private func hideMenuBarIcon() {
        BindingStore.shared.showMenuBarIcon = false
        // statusItem is set to nil via the NotificationCenter observer above
    }
}
