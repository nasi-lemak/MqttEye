import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    keepDataOutOfBackups()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// Saved values, snapshots and recordings may be confidential. As on
  /// Android, they stay out of backups; Settings, Backup is the way to move.
  private func keepDataOutOfBackups() {
    let files = FileManager.default
    guard
      var dir = try? files.url(
        for: .applicationSupportDirectory, in: .userDomainMask,
        appropriateFor: nil, create: true)
    else { return }
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try? dir.setResourceValues(values)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
