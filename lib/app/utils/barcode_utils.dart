import 'package:mobile_scanner/mobile_scanner.dart';

/// Returns the scanned value, normalized.
///
/// iOS has no UPC-A type: it reads a 12-digit UPC-A as a 13-digit EAN-13 and
/// adds a leading '0' (012345678905 -> 0012345678905). An EAN-13 that starts
/// with '0' is by definition a UPC-A, so we drop that extra zero to get the
/// same value on iOS and Android.
String? normalizeBarcode(Barcode barcode) {
  final value = barcode.rawValue?.trim();
  if (value == null || value.isEmpty) return null;

  if (barcode.format == BarcodeFormat.ean13 &&
      value.length == 13 &&
      value.startsWith('0')) {
    return value.substring(1);
  }
  return value;
}
