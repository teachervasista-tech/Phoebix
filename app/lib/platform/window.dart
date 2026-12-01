/// Closing the PC window: the Windows runner (windows/runner/flutter_window.cpp) asks the app before it closes,
/// so Phoebix can take its closing backup, as the Python app did. Elsewhere this does nothing.
library;

import 'dart:io';

import 'package:flutter/services.dart';

const _channel = MethodChannel('phoebix/window');

/// From now on, closing the window runs [beforeClose] first (at most once), then closes.
Future<void> runBeforeWindowCloses(Future<void> Function() beforeClose) async {
  if (!Platform.isWindows) return;
  _channel.setMethodCallHandler((call) async {
    if (call.method != 'closeRequested') return;
    try {
      await beforeClose();
    } finally {
      await _channel.invokeMethod<void>('close');
    }
  });
  try {
    await _channel.invokeMethod<void>('handleClose');
  } on MissingPluginException {
    // Not the Phoebix runner (widget tests): the window closes as usual.
  }
}
