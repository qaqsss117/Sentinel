#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <flutter_windows.h>
#include <windows.h>

#include <algorithm>

#include "flutter_window.h"
#include "utils.h"

namespace {

// Keep in sync with desktopWindowOptions in lib/common/window.dart. Launching
// the app again shows this window even if Dart has not restored its bounds yet.
constexpr double kDefaultWidth = 1200;
constexpr double kDefaultHeight = 800;

// Creates the window in the center of the primary work area, in logical pixels.
bool CreateMainWindow(FlutterWindow &window) {
  RECT area;
  if (!::SystemParametersInfo(SPI_GETWORKAREA, 0, &area, 0)) {
    return window.Create(L"SentinelVPN", Win32Window::Point(10, 10),
                         Win32Window::Size(1200, 800));
  }
  const HMONITOR primary =
      ::MonitorFromPoint(POINT{0, 0}, MONITOR_DEFAULTTOPRIMARY);
  const double scale = FlutterDesktopGetDpiForMonitor(primary) / 96.0;
  const double area_width = (area.right - area.left) / scale;
  const double area_height = (area.bottom - area.top) / scale;
  const double width = std::min(kDefaultWidth, area_width);
  const double height = std::min(kDefaultHeight, area_height);
  const Win32Window::Point origin(
      static_cast<unsigned int>(area.left / scale + (area_width - width) / 2),
      static_cast<unsigned int>(area.top / scale + (area_height - height) / 2));
  const Win32Window::Size size(static_cast<unsigned int>(width),
                               static_cast<unsigned int>(height));
  return window.Create(L"SentinelVPN", origin, size);
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  if (!CreateMainWindow(window)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
