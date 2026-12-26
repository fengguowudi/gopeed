import Cocoa
import FlutterMacOS
import desktop_multi_window

class MainFlutterWindow: NSWindow {
  private var hideOnFirstOrder = true
  private var childWindowCloseObservers: [ObjectIdentifier: NSObjectProtocol] = [:]

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    MainFlutterWindow.registerWindowPlugins(flutterViewController)
    FlutterMultiWindowPlugin.setOnWindowCreatedCallback { [weak self] controller in
      MainFlutterWindow.registerWindowPlugins(controller)
      self?.releaseChildEngineOnClose(controller)
    }

    super.awakeFromNib()
  }

  private static func registerWindowPlugins(_ controller: FlutterViewController) {
    let channel = FlutterMethodChannel(
      name: "gopeed/window_host", binaryMessenger: controller.engine.binaryMessenger)
    channel.setMethodCallHandler { [weak controller] call, result in
      guard call.method == "getHandle" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard call.arguments == nil else {
        result(FlutterError(code: "invalid-arguments", message: "getHandle takes no arguments", details: nil))
        return
      }
      guard let window = controller?.view.window else {
        result(FlutterError(code: "window-closed", message: "Window is unavailable", details: nil))
        return
      }
      let pointer = Unmanaged.passUnretained(window).toOpaque()
      result(Int64(Int(bitPattern: pointer)))
    }
    RegisterGeneratedPlugins(registry: controller)
  }

  // desktop_multi_window removes closed windows from its registry, but plugin
  // channels can still retain the window/controller/engine cycle. NSWindow.close
  // alone therefore leaves each child Dart isolate and its heap running.
  private func releaseChildEngineOnClose(_ controller: FlutterViewController) {
    guard let window = controller.view.window else { return }
    let key = ObjectIdentifier(window)
    childWindowCloseObservers[key] = NotificationCenter.default.addObserver(
      forName: NSWindow.willCloseNotification, object: window, queue: .main
    ) { [weak self, weak controller, weak window] _ in
      if let observer = self?.childWindowCloseObservers.removeValue(forKey: key) {
        NotificationCenter.default.removeObserver(observer)
      }
      // Let close notifications and the plugin's registry removal finish before
      // tearing down the engine that delivered the close request.
      DispatchQueue.main.async { [weak controller, weak window] in
        window?.delegate = nil
        controller?.engine.shutDownEngine()
        window?.contentViewController = nil
      }
    }
  }

  deinit {
    for observer in childWindowCloseObservers.values {
      NotificationCenter.default.removeObserver(observer)
    }
  }

  override public func order(_ place: NSWindow.OrderingMode, relativeTo otherWin: Int) {
    super.order(place, relativeTo: otherWin)
    // Hide the nib's initial order only. Dart decides when to show the window.
    if hideOnFirstOrder {
      hideOnFirstOrder = false
      setIsVisible(false)
    }
  }
}
