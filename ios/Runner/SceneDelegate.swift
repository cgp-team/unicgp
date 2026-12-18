import Flutter
import SwiftUI
import UIKit

@objc final class SceneDelegate: FlutterSceneDelegate {
  static weak var shared: SceneDelegate?

  var methodChannel: FlutterMethodChannel?

  private let tabsModel = NativeTabsModel()

  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    guard let flutterViewController = window?.rootViewController as? FlutterViewController else {
      return
    }
    SceneDelegate.shared = self
    let componentsChannel = FlutterMethodChannel(
      name: "com.shanxiang.buspost/ios_components",
      binaryMessenger: flutterViewController.binaryMessenger
    )
    methodChannel = componentsChannel
    componentsChannel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "isLiquidGlassAvailable":
        if #available(iOS 26.0, *) {
          result(true)
        } else {
          result(false)
        }
      case "setTabState":
        self?.updateTabs(with: call.arguments)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    tabsModel.onSelect = { [weak self] index in
      self?.methodChannel?.invokeMethod("selectTab", arguments: ["index": index])
    }
    let rootView = NativeTabBarView(
      model: tabsModel,
      flutterViewController: flutterViewController
    )
    window?.rootViewController = UIHostingController(rootView: rootView)
  }

  override func sceneDidDisconnect(_ scene: UIScene) {
    if SceneDelegate.shared === self {
      SceneDelegate.shared = nil
    }
    methodChannel = nil
    super.sceneDidDisconnect(scene)
  }

  func updateTabs(with arguments: Any?) {
    guard let arguments = arguments as? [String: Any] else { return }
    tabsModel.sync(
      visible: arguments["visible"] as? Bool ?? false,
      index: arguments["index"] as? Int ?? 0,
      dark: arguments["dark"] as? Bool ?? false
    )
  }
}

final class NativeTabsModel: ObservableObject {
  @Published var selectedIndex = 0
  @Published var visible = true
  @Published var dark = false

  var onSelect: ((Int) -> Void)?

  func userSelect(_ index: Int) {
    guard selectedIndex != index else { return }
    selectedIndex = index
    onSelect?(index)
  }

  func sync(visible: Bool, index: Int, dark: Bool) {
    self.visible = visible
    selectedIndex = index
    self.dark = dark
  }
}

struct NativeTabBarView: View {
  @ObservedObject var model: NativeTabsModel
  let flutterViewController: FlutterViewController

  var body: some View {
    if #available(iOS 26.0, *) {
      TabView(selection: Binding(
        get: { model.selectedIndex },
        set: { model.userSelect($0) }
      )) {
        Tab("首页", systemImage: "house", value: 0) { flutterContent }
        Tab("商城", systemImage: "storefront", value: 1) { flutterContent }
        Tab("订单", systemImage: "shippingbox", value: 2) { flutterContent }
        Tab("我的", systemImage: "person", value: 3) { flutterContent }
      }
      .tabBarMinimizeBehavior(.onScrollDown)
      .toolbar(model.visible ? .visible : .hidden, for: .tabBar)
      .preferredColorScheme(model.dark ? .dark : .light)
    } else {
      flutterContent
    }
  }

  private var flutterContent: some View {
    FlutterViewControllerRepresentable(controller: flutterViewController)
  }
}

struct FlutterViewControllerRepresentable: UIViewControllerRepresentable {
  let controller: FlutterViewController

  func makeUIViewController(context: Context) -> FlutterViewController {
    controller
  }

  func updateUIViewController(
    _ uiViewController: FlutterViewController,
    context: Context
  ) {}
}
