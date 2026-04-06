import Foundation
import Combine

class BindingStore: ObservableObject {
    static let shared = BindingStore()

    @Published var bindings: [HotkeyBinding] = []

    // Stored directly in UserDefaults as a computed property so init is clean
    var showMenuBarIcon: Bool {
        get { UserDefaults.standard.object(forKey: "showMenuBarIcon") as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey: "showMenuBarIcon")
            objectWillChange.send()
            NotificationCenter.default.post(name: .menuBarIconVisibilityChanged, object: newValue)
        }
    }

    private init() {
        load()
    }

    func load() {
        guard let data = UserDefaults.standard.data(forKey: "bindings"),
              let decoded = try? JSONDecoder().decode([HotkeyBinding].self, from: data)
        else { return }
        bindings = decoded
    }

    func save() {
        guard let data = try? JSONEncoder().encode(bindings) else { return }
        UserDefaults.standard.set(data, forKey: "bindings")
    }

    func add(_ binding: HotkeyBinding) {
        bindings.append(binding)
        save()
    }

    func remove(at offsets: IndexSet) {
        bindings.remove(atOffsets: offsets)
        save()
    }

    func update(_ binding: HotkeyBinding) {
        guard let index = bindings.firstIndex(where: { $0.id == binding.id }) else { return }
        bindings[index] = binding
        save()
    }
}

extension Notification.Name {
    static let menuBarIconVisibilityChanged = Notification.Name("menuBarIconVisibilityChanged")
}
