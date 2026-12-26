// Template for Xcode DeviceActivityMonitor App Extension target.
// Add a Device Activity Monitor Extension target in Xcode, enable the
// `com.apple.developer.family-controls` entitlement and App Group `group.com.focushq.app`
// on both Runner and the Extension target.

#if canImport(DeviceActivity) && canImport(ManagedSettings)
import DeviceActivity
import ManagedSettings
import Foundation

@available(iOS 16.0, *)
class FocusDeviceActivityMonitor: DeviceActivityMonitor {
    private let store = ManagedSettingsStore()

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        // Read shared App Group selection tokens and apply ManagedSettingsStore shields.
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        store.clearAllSettings()
    }
}
#endif
