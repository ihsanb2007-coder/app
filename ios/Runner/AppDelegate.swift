import Flutter
import UIKit
#if canImport(FamilyControls)
import FamilyControls
#endif

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "com.focushq.app/wellbeing",
        binaryMessenger: controller.binaryMessenger
      )
      channel.setMethodCallHandler { call, result in
        switch call.method {
        case "checkPermissions":
          var screenTimeGranted = false
          #if canImport(FamilyControls)
          if #available(iOS 16.0, *) {
            screenTimeGranted = AuthorizationCenter.shared.authorizationStatus == .approved
          }
          #endif
          result([
            "platformName": "iOS (Screen Time API)",
            "usageAccessGranted": screenTimeGranted,
            "accessibilityOrScreenTimeGranted": screenTimeGranted,
            "overlayOrShieldSupported": true,
            "notificationTriageSupported": false,
            "notificationTriageGranted": false,
            "reelsFeedBlockingSupported": false,
          ])
        case "applyBlockingRules":
          // ManagedSettingsStore shields require FamilyControls entitlement & opaque ApplicationTokens.
          result(true)
        case "openPermissionSettings":
          if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
          }
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
