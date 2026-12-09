import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let messenger = registrar(forPlugin: "SystemShare")?.messenger() {
      let channel = FlutterMethodChannel(
        name: "com.shanxiang.buspost/share",
        binaryMessenger: messenger
      )
      channel.setMethodCallHandler { [weak self] call, result in
        guard call.method == "shareText" else {
          result(FlutterMethodNotImplemented)
          return
        }
        guard
          let text = (call.arguments as? [String: Any])?["text"] as? String,
          !text.isEmpty,
          let presenter = self?.window?.rootViewController
        else {
          result(false)
          return
        }
        let controller = UIActivityViewController(
          activityItems: [text],
          applicationActivities: nil
        )
        if let popover = controller.popoverPresentationController,
          let view = presenter.view {
          popover.sourceView = view
          popover.sourceRect = CGRect(
            x: view.bounds.midX,
            y: view.bounds.maxY - 80,
            width: 1,
            height: 1
          )
        }
        controller.completionWithItemsHandler = { _, _, _, _ in result(true) }
        presenter.present(controller, animated: true)
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
