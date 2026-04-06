import SwiftUI
import AppKit

struct BindingRowView: View {
    @Binding var binding: HotkeyBinding
    @EnvironmentObject var store: BindingStore

    @State private var isRecording = false
    @State private var monitor: Any?
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 14) {
            // App icon
            Image(nsImage: NSWorkspace.shared.icon(forFile: binding.appPath))
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .frame(width: 36, height: 36)

            // App info
            VStack(alignment: .leading, spacing: 2) {
                Text(binding.appName)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                if !binding.appBundleID.isEmpty {
                    Text(binding.appBundleID)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            // Shortcut recorder
            shortcutButton

            // Delete button — only visible on hover
            Button {
                deleteBinding()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(Color(NSColor.tertiaryLabelColor))
            }
            .buttonStyle(.plain)
            .help("移除绑定")
            .opacity(isHovered ? 1 : 0)
            .animation(.easeInOut(duration: 0.12), value: isHovered)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            isHovered
                ? Color.primary.opacity(0.04)
                : Color.clear
        )
        .animation(.easeInOut(duration: 0.12), value: isHovered)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
    }

    // MARK: - Shortcut Button

    @ViewBuilder
    var shortcutButton: some View {
        Button(action: toggleRecording) {
            if isRecording {
                // Recording state
                HStack(spacing: 6) {
                    Circle()
                        .fill(.red)
                        .frame(width: 6, height: 6)
                    Text("请按快捷键…")
                        .font(.callout)
                }
                .foregroundStyle(.red)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 7)
                        .fill(Color.red.opacity(0.08))
                        .overlay(
                            RoundedRectangle(cornerRadius: 7)
                                .stroke(Color.red.opacity(0.35), lineWidth: 1)
                        )
                )
            } else if binding.hasHotkey {
                // Key-cap style
                keyCap(binding.displayString)
            } else {
                // Placeholder
                Text("点击设置")
                    .font(.callout)
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .overlay(
                        RoundedRectangle(cornerRadius: 7)
                            .stroke(Color.secondary.opacity(0.25), lineWidth: 1)
                            .allowsHitTesting(false)
                    )
            }
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.15), value: isRecording)
        .animation(.easeInOut(duration: 0.15), value: binding.hasHotkey)
    }

    func keyCap(_ label: String) -> some View {
        Text(label)
            .font(.system(.callout, design: .rounded, weight: .semibold))
            .foregroundStyle(.primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                ZStack {
                    // Bottom shadow layer (depth effect)
                    RoundedRectangle(cornerRadius: 7)
                        .fill(Color(NSColor.separatorColor).opacity(0.6))
                        .offset(y: 1.5)
                    // Main key surface
                    RoundedRectangle(cornerRadius: 7)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(NSColor.controlColor).opacity(1.0),
                                    Color(NSColor.controlColor).opacity(0.85)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 7)
                                .stroke(Color(NSColor.separatorColor), lineWidth: 0.5)
                        )
                }
            )
    }

    // MARK: - Recording

    private func toggleRecording() {
        isRecording ? stopRecording() : startRecording()
    }

    private func startRecording() {
        isRecording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 { // Escape — cancel
                self.stopRecording()
                return nil
            }
            let mods = HotkeyManager.carbonModifiers(from: event.modifierFlags)
            guard mods != 0 else { return nil }
            self.binding.keyCode = UInt32(event.keyCode)
            self.binding.carbonModifiers = mods
            self.store.update(self.binding)
            self.stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        isRecording = false
        if let m = monitor {
            NSEvent.removeMonitor(m)
            monitor = nil
        }
    }

    // MARK: - Delete

    private func deleteBinding() {
        guard let idx = store.bindings.firstIndex(where: { $0.id == binding.id }) else { return }
        store.remove(at: IndexSet([idx]))
    }
}
