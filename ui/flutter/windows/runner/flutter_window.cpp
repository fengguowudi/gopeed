#include "flutter_window.h"

#include <desktop_multi_window/desktop_multi_window_plugin.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <cstdint>
#include <optional>

#include "flutter/generated_plugin_registrant.h"

namespace {

void RegisterWindowPlugins(flutter::FlutterViewController* controller) {
  auto* engine = controller->engine();
  const HWND view = controller->view()->GetNativeWindow();
  flutter::MethodChannel<flutter::EncodableValue> channel(
      engine->messenger(), "gopeed/window_host",
      &flutter::StandardMethodCodec::GetInstance());
  // The engine's messenger owns the handler. Capture only its view HWND.
  channel.SetMethodCallHandler(
      [view](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() != "getHandle") {
          result->NotImplemented();
          return;
        }
        if (call.arguments() && !call.arguments()->IsNull()) {
          result->Error("invalid-arguments", "getHandle takes no arguments");
          return;
        }
        const HWND window = ::GetAncestor(view, GA_ROOT);
        if (!window || window == view) {
          result->Error("window-closed", "Window is unavailable");
          return;
        }
        result->Success(flutter::EncodableValue(reinterpret_cast<int64_t>(window)));
      });
  RegisterPlugins(engine);
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  // Both the host and desktop_multi_window need the view's top-level HWND.
  SetChildContent(flutter_controller_->view()->GetNativeWindow());
  DesktopMultiWindowSetWindowCreatedCallback([](void* controller) {
    RegisterWindowPlugins(static_cast<flutter::FlutterViewController*>(controller));
  });
  RegisterWindowPlugins(flutter_controller_.get());

  // Dart's window_manager bootstrap decides whether the main window should be
  // shown. This preserves --hidden startup for tray/autostart launches.
  flutter_controller_->engine()->SetNextFrameCallback([&]() {});

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      if (flutter_controller_ && flutter_controller_->engine()) {
        flutter_controller_->engine()->ReloadSystemFonts();
      }
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
