import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ShareIntentChannel")
    let channel = FlutterMethodChannel(
      name: "aeroconvert/share_intake",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "takePendingShares" else {
        result.notImplemented()
        return
      }

      let defaults = UserDefaults(suiteName: "group.com.example.pdf")
      guard let selection = defaults?.dictionary(forKey: "pendingShareSelection") else {
        result(["files": [], "toolId": NSNull()])
        return
      }
      defaults?.removeObject(forKey: "pendingShareSelection")
      result(selection)
    }
  }
}
