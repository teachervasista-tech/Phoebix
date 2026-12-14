/// Scanning with the phone's camera: barcodes on packs (EAN-13, GS1 DataMatrix with batch and expiry, Code 128)
/// and the PC's pairing QR code. A USB or Bluetooth scanner needs none of this: it types into the search field.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'words.dart';

/// Phones and tablets have a camera to scan with; the PC uses a barcode scanner.
bool get cameraScanning => Platform.isAndroid || Platform.isIOS;

/// Opens the camera until a code that [accept] takes is seen; gives its text, or null if the user went back.
Future<String?> scanWithCamera(BuildContext context, {String? title, bool Function(String)? accept}) =>
    Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => ScanPage(title: title, accept: accept)));

/// A camera button for a search field's end, shown only where there is a camera to scan with.
Widget? cameraButton(BuildContext context, void Function(String code) onScanned) => !cameraScanning
    ? null
    : IconButton(
        key: const Key('camera-scan'),
        tooltip: context.l.scanWithTheCamera,
        icon: const Icon(Icons.photo_camera_outlined),
        onPressed: () async {
          final code = await scanWithCamera(context);
          if (code != null) onScanned(code);
        },
      );

class ScanPage extends StatefulWidget {
  const ScanPage({this.title, this.accept, super.key});

  /// Null: 'Scan a barcode'.
  final String? title;
  final bool Function(String)? accept;

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _controller = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates, formats: const [
    BarcodeFormat.ean13, BarcodeFormat.ean8, BarcodeFormat.upcA, BarcodeFormat.upcE, BarcodeFormat.code128,
    BarcodeFormat.code39, BarcodeFormat.dataMatrix, BarcodeFormat.qrCode,
  ]);
  var _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _found(BarcodeCapture capture) {
    if (_done) return;
    final accept = widget.accept ?? (String v) => v.trim().isNotEmpty;
    final value = capture.barcodes.map((b) => b.rawValue ?? '').where(accept).firstOrNull;
    if (value == null) return;
    _done = true;
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title ?? context.l.scanABarcode), actions: [
          IconButton(tooltip: context.l.torch, icon: const Icon(Icons.flashlight_on_outlined),
              onPressed: _controller.toggleTorch),
        ]),
        body: Stack(fit: StackFit.expand, children: [
          MobileScanner(controller: _controller, onDetect: _found),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.all(24),
              child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.all(Radius.circular(8))),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Text(context.l.holdTheCodeInsideTheFrame, style: TextStyle(color: Colors.white)),
                ),
              ),
            ),
          ),
        ]),
      );
}
