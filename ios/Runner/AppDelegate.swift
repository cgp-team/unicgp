import Flutter
import PhotosUI
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var pendingImageResult: FlutterResult?
  private var pluginRegistrar: FlutterPluginRegistrar?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    pluginRegistrar = engineBridge.pluginRegistry.registrar(forPlugin: "UniCGP")
    let messenger = engineBridge.applicationRegistrar.messenger()
    let shareChannel = FlutterMethodChannel(
      name: "com.shanxiang.buspost/share",
      binaryMessenger: messenger
    )
    shareChannel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "shareText" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard
        let text = (call.arguments as? [String: Any])?["text"] as? String,
        !text.isEmpty,
        let presenter = self?.pluginRegistrar?.viewController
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
    let evidenceChannel = FlutterMethodChannel(
      name: "com.shanxiang.buspost/evidence",
      binaryMessenger: messenger
    )
    evidenceChannel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "pickImage" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.pickImage(result: result)
    }
  }

  private func pickImage(result: @escaping FlutterResult) {
    guard pendingImageResult == nil else {
      result(FlutterError(
        code: "in_progress",
        message: "An image picker is already open",
        details: nil
      ))
      return
    }
    guard var presenter = pluginRegistrar?.viewController else {
      result(FlutterError(code: "unavailable", message: "No presenter", details: nil))
      return
    }
    while let presented = presenter.presentedViewController {
      presenter = presented
    }
    pendingImageResult = result
    var configuration = PHPickerConfiguration()
    configuration.filter = .images
    configuration.selectionLimit = 1
    let controller = PHPickerViewController(configuration: configuration)
    controller.delegate = self
    presenter.present(controller, animated: true)
  }

  private func finishImageSelection(_ response: Any?) {
    guard Thread.isMainThread else {
      DispatchQueue.main.async { [weak self] in
        self?.finishImageSelection(response)
      }
      return
    }
    guard let result = pendingImageResult else { return }
    pendingImageResult = nil
    result(response)
  }

  private func copyImage(at source: URL) throws -> String {
    let pathExtension = source.pathExtension.isEmpty ? "jpg" : source.pathExtension
    let target = FileManager.default.temporaryDirectory
      .appendingPathComponent("evidence-\(UUID().uuidString).\(pathExtension)")
    try FileManager.default.copyItem(at: source, to: target)
    return target.path
  }
}

@available(iOS 14.0, *)
extension AppDelegate: PHPickerViewControllerDelegate {
  func picker(
    _ picker: PHPickerViewController,
    didFinishPicking results: [PHPickerResult]
  ) {
    picker.dismiss(animated: true)
    guard let provider = results.first?.itemProvider else {
      finishImageSelection(nil)
      return
    }
    guard provider.hasItemConformingToTypeIdentifier("public.image") else {
      finishImageSelection(FlutterError(
        code: "read_failed",
        message: "The selected item is not an image",
        details: nil
      ))
      return
    }
    provider.loadFileRepresentation(forTypeIdentifier: "public.image") {
      [weak self] url, error in
      guard let self = self else { return }
      var response: Any?
      if let url = url {
        do {
          response = try self.copyImage(at: url)
        } catch {
          response = FlutterError(
            code: "read_failed",
            message: "The selected image cannot be copied",
            details: error.localizedDescription
          )
        }
      } else {
        response = FlutterError(
          code: "read_failed",
          message: "The selected image cannot be opened",
          details: error?.localizedDescription
        )
      }
      self.finishImageSelection(response)
    }
  }
}
