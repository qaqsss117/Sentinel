import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart' show WindowProps;
import 'package:flutter/material.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

WindowOptions desktopWindowOptions(WindowProps props, Size available) {
  // The original 850x800 default predates the desktop artboard. Moving the
  // window saves its position with that size, so only the size is compared.
  // Keep the replacement in sync with windows/runner/main.cpp.
  const original = WindowProps();
  final preferred =
      props.width == original.width && props.height == original.height
      ? const Size(1200, 800)
      : Size(props.width, props.height);
  final minimum = Size(
    math.min(740, available.width),
    math.min(500, available.height),
  );
  return WindowOptions(
    size: Size(
      preferred.width.clamp(minimum.width, available.width),
      preferred.height.clamp(minimum.height, available.height),
    ),
    minimumSize: minimum,
  );
}

class Window {
  /// Applies the final frame, size and position while the window is hidden.
  /// Must finish before any page is shown, including the legal consent.
  Future<void> prepare(WindowProps props, int version) async {
    final acquire = await singleInstanceLock.acquire();
    if (!acquire) {
      exit(0);
    }
    await windowManager.ensureInitialized();
    if (!Platform.isMacOS || version > 10) {
      await windowManager.setTitleBarStyle(TitleBarStyle.hidden);
    }
    final primary = await screenRetriever.getPrimaryDisplay();
    Rect workArea(Display display) =>
        (display.visiblePosition ?? Offset.zero) &
        (display.visibleSize ?? display.size);

    var bounds = workArea(primary);
    Offset? position;
    if (props.left != null && props.top != null && !Platform.isMacOS) {
      final saved = Offset(props.left!, props.top!);
      for (final display in await screenRetriever.getAllDisplays()) {
        final area = workArea(display);
        if (area.contains(saved)) {
          bounds = area;
          position = saved;
          break;
        }
      }
    }
    final options = desktopWindowOptions(props, bounds.size);
    await windowManager.waitUntilReadyToShow(options);
    await windowManager.setResizable(true);
    if (!Platform.isMacOS) {
      final size = options.size!;
      await windowManager.setPosition(
        position == null
            ? bounds.center - size.center(Offset.zero)
            : Offset(
                position.dx.clamp(bounds.left, bounds.right - size.width),
                position.dy.clamp(bounds.top, bounds.bottom - size.height),
              ),
      );
    }
  }

  /// Hands closing over to the application once it is about to run.
  init() async {
    if (Platform.isWindows) {
      protocol.register("clash");
      protocol.register("clashmeta");
      protocol.register("flclash");
      protocol.register("sentinelvpn");
    }
    await windowManager.setPreventClose(true);
  }

  /// Shows a startup page once it is drawn, so no blank window is visible.
  Future<void> showStartup() async {
    await WidgetsBinding.instance.waitUntilFirstFrameRasterized.timeout(
      const Duration(seconds: 3),
      onTimeout: () {},
    );
    await show();
  }

  show() async {
    render?.resume();
    await windowManager.show();
    await windowManager.focus();
    await windowManager.setSkipTaskbar(false);
  }

  Future<bool> get isVisible async {
    final value = await windowManager.isVisible();
    commonPrint.log("window visible check: $value");
    return value;
  }

  close() async {
    exit(0);
  }

  hide() async {
    render?.pause();
    await windowManager.hide();
    await windowManager.setSkipTaskbar(true);
  }
}

final window = system.isDesktop ? Window() : null;
