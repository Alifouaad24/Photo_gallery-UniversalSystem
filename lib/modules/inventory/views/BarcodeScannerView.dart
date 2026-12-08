import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:photo_gallery/app/utils/barcode_utils.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class BarcodeScannerView extends StatefulWidget {
  const BarcodeScannerView({super.key});

  @override
  State<BarcodeScannerView> createState() => _BarcodeScannerViewState();
}

class _BarcodeScannerViewState extends State<BarcodeScannerView> {

  bool scanned = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Scan Barcode"),
      ),
      body: MobileScanner(
        onDetect: (capture) {

          if (scanned) return;

          final barcode = normalizeBarcode(capture.barcodes.first);

          if (barcode != null) {
            scanned = true;

            Get.back(result: barcode);
          }
        },
      ),
    );
  }
}