import Carbon
import AppKit

// Global C-compatible callback — must be a free function, not a closure
private func hotKeyEventHandler(
    _ nextHandler: EventHandlerCallRef?,
    _ theEvent: EventRef?,
    _ userData: UnsafeMutableRawPointer?
) -> OSStatus {
    var hkID = EventHotKeyID()
    let status = GetEventParameter(
        theEvent,
        EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID),
        nil,
        MemoryLayout<EventHotKeyID>.size,
        nil,
        &hkID
    )
    guard status == noErr else { return status }
    HotkeyManager.shared.handle(numericID: hkID.id)
    return noErr
}

final class HotkeyManager {
    static let shared = HotkeyManager()

    // numericID -> (EventHotKeyRef, binding UUID)
    private var registeredKeys: [UInt32: (EventHotKeyRef, UUID)] = [:]
    private var eventHandlerRef: EventHandlerRef?
    private var nextID: UInt32 = 1

    // Signature: 'APPS' = 0x41505053
    private let signature: UInt32 = 0x41505053

    private init() {}

    func install() {
        var eventSpec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(
            GetApplicationEventTarget(),
            hotKeyEventHandler,
            1,
            &eventSpec,
            nil,
            &eventHandlerRef
        )
    }

    func registerAll(_ bindings: [HotkeyBinding]) {
        // Unregister all
        for (_, (ref, _)) in registeredKeys {
            UnregisterEventHotKey(ref)
        }
        registeredKeys.removeAll()
        nextID = 1

        // Register each valid binding
        for binding in bindings where binding.hasHotkey {
            let hkID = EventHotKeyID(signature: signature, id: nextID)
            var ref: EventHotKeyRef?
            let status = RegisterEventHotKey(
                binding.keyCode,
                binding.carbonModifiers,
                hkID,
                GetApplicationEventTarget(),
                0,
                &ref
            )
            if status == noErr, let r = ref {
                registeredKeys[nextID] = (r, binding.id)
                nextID += 1
            }
        }
    }

    func handle(numericID: UInt32) {
        guard let (_, bindingID) = registeredKeys[numericID],
              let binding = BindingStore.shared.bindings.first(where: { $0.id == bindingID })
        else { return }
        AppActivator.activate(bundleID: binding.appBundleID, appPath: binding.appPath)
    }

    // MARK: - Modifier conversion

    static func carbonModifiers(from flags: NSEvent.ModifierFlags) -> UInt32 {
        var carbon: UInt32 = 0
        if flags.contains(.command) { carbon |= UInt32(cmdKey) }
        if flags.contains(.shift)   { carbon |= UInt32(shiftKey) }
        if flags.contains(.option)  { carbon |= UInt32(optionKey) }
        if flags.contains(.control) { carbon |= UInt32(controlKey) }
        return carbon
    }
}
