import AudioToolbox
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var alarmTimer: Timer?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()

    let alarmChannel = FlutterMethodChannel(
      name: "dev.anjaneya/rest_alarm",
      binaryMessenger: messenger
    )
    alarmChannel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "playCue":
        AudioServicesPlaySystemSound(1057)
        result(nil)
      case "startAlarm":
        self?.startAlarm()
        result(nil)
      case "stopAlarm":
        self?.stopAlarm()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let shareChannel = FlutterMethodChannel(
      name: "dev.anjaneya/share",
      binaryMessenger: messenger
    )
    shareChannel.setMethodCallHandler { [weak self] call, result in
      if call.method == "shareImage",
         let args = call.arguments as? [String: Any],
         let path = args["path"] as? String {
        let text = (args["text"] as? String) ?? "Trained with Anjaneya"
        self?.presentShareSheet(imagePath: path, text: text)
        result(true)
      } else if call.method == "openUrl",
                let args = call.arguments as? [String: Any],
                let urlStr = args["url"] as? String,
                let url = URL(string: urlStr) {
        DispatchQueue.main.async {
          UIApplication.shared.open(url)
        }
        result(true)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func startAlarm() {
    stopAlarm()
    AudioServicesPlaySystemSound(1005)
    alarmTimer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: true) { _ in
      AudioServicesPlaySystemSound(1005)
    }
  }

  private func stopAlarm() {
    alarmTimer?.invalidate()
    alarmTimer = nil
  }

  private func presentShareSheet(imagePath: String, text: String) {
    let url = URL(fileURLWithPath: imagePath)
    guard FileManager.default.fileExists(atPath: imagePath) else { return }
    DispatchQueue.main.async {
      guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
            let rootVC = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
        return
      }
      var topVC = rootVC
      while let presented = topVC.presentedViewController {
        topVC = presented
      }
      let activityVC = UIActivityViewController(
        activityItems: [url, text],
        applicationActivities: nil
      )
      if let popover = activityVC.popoverPresentationController {
        popover.sourceView = topVC.view
        popover.sourceRect = CGRect(
          x: topVC.view.bounds.midX,
          y: topVC.view.bounds.midY,
          width: 1,
          height: 1
        )
      }
      topVC.present(activityVC, animated: true)
    }
  }
}
