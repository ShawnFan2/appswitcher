import SwiftUI
import AppKit

struct SettingsView: View {
    @EnvironmentObject var store: BindingStore
    @EnvironmentObject var loginManager: LoginItemManager

    var body: some View {
        VStack(spacing: 0) {
            headerView
            Divider()

            if store.bindings.isEmpty {
                emptyStateView
            } else {
                bindingsList
            }

            Divider()
            footerView
        }
        .frame(minWidth: 520, minHeight: 420)
        .background(Color(NSColor.windowBackgroundColor))
    }

    // MARK: - Header

    var headerView: some View {
        HStack(spacing: 14) {
            // App icon badge
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.2, green: 0.5, blue: 1.0),
                                     Color(red: 0.4, green: 0.25, blue: 0.9)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 44, height: 44)
                    .shadow(color: .blue.opacity(0.3), radius: 6, x: 0, y: 3)
                Image(systemName: "keyboard.fill")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("App Switcher")
                    .font(.title3.weight(.semibold))
                Text("为应用绑定全局快捷键，一键直达")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button(action: addApp) {
                Label("添加应用", systemImage: "plus.circle.fill")
                    .font(.callout.weight(.medium))
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    // MARK: - Empty state

    var emptyStateView: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Color.secondary.opacity(0.08))
                    .frame(width: 80, height: 80)
                Image(systemName: "keyboard.badge.ellipsis")
                    .font(.system(size: 36))
                    .foregroundStyle(.quaternary)
            }

            VStack(spacing: 6) {
                Text("还没有快捷键绑定")
                    .font(.title3.weight(.medium))
                    .foregroundStyle(.secondary)
                Text("添加应用后，点击行中的快捷键区域录制组合键")
                    .font(.callout)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
            }

            Button(action: addApp) {
                Label("添加第一个应用", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(48)
    }

    // MARK: - Bindings list

    var bindingsList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach($store.bindings) { $binding in
                    BindingRowView(binding: $binding)
                        .environmentObject(store)
                    if binding.id != store.bindings.last?.id {
                        Divider().padding(.leading, 66)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - Footer

    var footerView: some View {
        HStack(spacing: 0) {
            // Toggles
            HStack(spacing: 18) {
                Toggle(isOn: Binding(
                    get: { loginManager.isEnabled },
                    set: { loginManager.setEnabled($0) }
                )) {
                    HStack(spacing: 5) {
                        Image(systemName: "power.circle.fill")
                            .foregroundStyle(.green)
                        Text("开机自启动")
                            .font(.callout)
                    }
                }
                .toggleStyle(.checkbox)

                Toggle(isOn: Binding(
                    get: { store.showMenuBarIcon },
                    set: { store.showMenuBarIcon = $0 }
                )) {
                    HStack(spacing: 5) {
                        Image(systemName: "menubar.rectangle")
                            .foregroundStyle(.blue)
                        Text("菜单栏图标")
                            .font(.callout)
                    }
                }
                .toggleStyle(.checkbox)
            }

            Spacer()

            if !store.bindings.isEmpty {
                Text("\(store.bindings.count) 个绑定")
                    .font(.caption)
                    .foregroundStyle(.quaternary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 11)
        .background(Color(NSColor.controlBackgroundColor))
    }

    // MARK: - Add app

    private func addApp() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = "选择"
        panel.message = "选择要绑定快捷键的应用"
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }

        let appName = url.deletingPathExtension().lastPathComponent
        let bundleID = Bundle(url: url)?.bundleIdentifier ?? ""
        if store.bindings.contains(where: { $0.appBundleID == bundleID && !bundleID.isEmpty }) { return }

        store.add(HotkeyBinding(
            appName: appName,
            appBundleID: bundleID,
            appPath: url.path,
            keyCode: 0,
            carbonModifiers: 0
        ))
    }
}
