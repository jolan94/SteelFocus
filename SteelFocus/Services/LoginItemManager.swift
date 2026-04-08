import Foundation
import ServiceManagement

/// Manages registering/unregistering SteelFocus as a macOS Login Item
/// so it automatically launches at system startup.
class LoginItemManager {
    static let shared = LoginItemManager()
    private init() {}

    // MARK: - Public API

    /// Whether the app is currently registered as a login item.
    var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    /// Register (or unregister) the app as a login item.
    /// - Parameter enabled: Pass `true` to enable, `false` to disable.
    @discardableResult
    func setEnabled(_ enabled: Bool) -> Bool {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            return true
        } catch {
            print("[LoginItemManager] Failed to \(enabled ? "register" : "unregister"): \(error)")
            return false
        }
    }
}
