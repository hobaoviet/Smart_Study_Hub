import 'dart:typed_data';

class PickedPdfFile {
  const PickedPdfFile({
    required this.name,
    required this.sizeBytes,
    this.bytes,
    this.path,
  });

  static const int maxPdfBytes = 20 * 1024 * 1024;

  final String name;
  final int sizeBytes;
  final Uint8List? bytes;
  final String? path;

  bool get isPdfExtension => name.trim().toLowerCase().endsWith('.pdf');
  bool get isEmpty => sizeBytes <= 0;
  bool get exceedsMaxSize => sizeBytes > maxPdfBytes;
}
