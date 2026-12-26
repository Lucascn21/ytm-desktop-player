#include "flutter_window.h"

#include <optional>

#include "flutter/generated_plugin_registrant.h"

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  // Configuración del canal nativo para Teclas Multimedia de Windows
  media_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      flutter_controller_->engine()->messenger(),
      "io.github.lucascn21.ytm_desktop_player/media_keys",
      &flutter::StandardMethodCodec::GetInstance());

  // Registrar HotKeys Globales de Windows para teclas multimedia (funcionan en segundo plano / minimizado)
  hotkey_hwnd_ = GetHandle();
  if (hotkey_hwnd_ != nullptr) {
    if (!RegisterHotKey(hotkey_hwnd_, 101, MOD_NOREPEAT, VK_MEDIA_PLAY_PAUSE)) {
      OutputDebugStringW(L"[YTM] Failed to register VK_MEDIA_PLAY_PAUSE hotkey\n");
    }
    if (!RegisterHotKey(hotkey_hwnd_, 102, MOD_NOREPEAT, VK_MEDIA_NEXT_TRACK)) {
      OutputDebugStringW(L"[YTM] Failed to register VK_MEDIA_NEXT_TRACK hotkey\n");
    }
    if (!RegisterHotKey(hotkey_hwnd_, 103, MOD_NOREPEAT, VK_MEDIA_PREV_TRACK)) {
      OutputDebugStringW(L"[YTM] Failed to register VK_MEDIA_PREV_TRACK hotkey\n");
    }
    if (!RegisterHotKey(hotkey_hwnd_, 104, MOD_NOREPEAT, VK_MEDIA_STOP)) {
      OutputDebugStringW(L"[YTM] Failed to register VK_MEDIA_STOP hotkey\n");
    }
  }

  flutter_controller_->engine()->SetNextFrameCallback([this]() {
    if (GetHandle() != nullptr) {
      this->Show();
    }
  });

  flutter_controller_->ForceRedraw();
  return true;
}

void FlutterWindow::OnDestroy() {
  if (hotkey_hwnd_ != nullptr) {
    UnregisterHotKey(hotkey_hwnd_, 101);
    UnregisterHotKey(hotkey_hwnd_, 102);
    UnregisterHotKey(hotkey_hwnd_, 103);
    UnregisterHotKey(hotkey_hwnd_, 104);
    hotkey_hwnd_ = nullptr;
  }
  media_channel_ = nullptr;

  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Manejo de teclas multimedia globales con la app desenfocada o en segundo plano
  if (message == WM_HOTKEY && media_channel_) {
    switch (wparam) {
      case 101:
        media_channel_->InvokeMethod("playPause", nullptr);
        return 0;
      case 102:
        media_channel_->InvokeMethod("nextTrack", nullptr);
        return 0;
      case 103:
        media_channel_->InvokeMethod("prevTrack", nullptr);
        return 0;
      case 104:
        media_channel_->InvokeMethod("stop", nullptr);
        return 0;
    }
  }

  // Manejo de comandos multimedia estándar de Windows cuando la app tiene foco
  if (message == WM_APPCOMMAND && media_channel_) {
    DWORD cmd = GET_APPCOMMAND_LPARAM(lparam);
    if (cmd == APPCOMMAND_MEDIA_PLAY_PAUSE || cmd == APPCOMMAND_MEDIA_PLAY || cmd == APPCOMMAND_MEDIA_PAUSE) {
      media_channel_->InvokeMethod("playPause", nullptr);
      return TRUE;
    } else if (cmd == APPCOMMAND_MEDIA_NEXTTRACK) {
      media_channel_->InvokeMethod("nextTrack", nullptr);
      return TRUE;
    } else if (cmd == APPCOMMAND_MEDIA_PREVIOUSTRACK) {
      media_channel_->InvokeMethod("prevTrack", nullptr);
      return TRUE;
    } else if (cmd == APPCOMMAND_MEDIA_STOP) {
      media_channel_->InvokeMethod("stop", nullptr);
      return TRUE;
    }
  }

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
