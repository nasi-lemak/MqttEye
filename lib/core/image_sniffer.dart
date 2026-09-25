import 'dart:convert';
import 'dart:typed_data';

/// A payload that is a picture (camera snapshots etc.).
class PayloadImage {
  const PayloadImage(this.format, this.bytes, {this.base64 = false});

  /// `JPEG`, `PNG`, `GIF`, `WebP` or `BMP`.
  final String format;

  /// The encoded image, ready for `Image.memory`.
  final Uint8List bytes;

  /// True when the payload carried the image as base64 text.
  final bool base64;
}

/// Recognises images by their magic bytes, raw or base64 encoded (including
/// `data:image/...;base64,` URIs).
class ImageSniffer {
  ImageSniffer._();

  static String? format(Uint8List b) {
    bool starts(List<int> sig, [int at = 0]) {
      if (b.length < at + sig.length) return false;
      for (var i = 0; i < sig.length; i++) {
        if (b[at + i] != sig[i]) return false;
      }
      return true;
    }

    if (starts(const [0xFF, 0xD8, 0xFF])) return 'JPEG';
    if (starts(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
      return 'PNG';
    }
    if (starts(const [0x47, 0x49, 0x46, 0x38])) return 'GIF';
    if (starts(const [0x52, 0x49, 0x46, 0x46]) &&
        starts(const [0x57, 0x45, 0x42, 0x50], 8)) {
      return 'WebP';
    }
    if (starts(const [0x42, 0x4D]) && b.length > 26) {
      // BMP: check the declared file size to avoid matching text "BM…".
      final size = b[2] | b[3] << 8 | b[4] << 16 | b[5] << 24;
      if (size == b.length) return 'BMP';
    }
    return null;
  }

  static final _dataUri = RegExp(r'^data:image/[\w.+-]+;base64,');

  static PayloadImage? detect(Uint8List payload) {
    final raw = format(payload);
    if (raw != null) return PayloadImage(raw, payload);
    // Base64 text: at least a few hundred bytes, starts like an image.
    if (payload.length < 64 || payload.length > 20 * 1024 * 1024) return null;
    String text;
    try {
      text = ascii.decode(payload).trim();
    } on FormatException {
      return null;
    }
    text = text.replaceFirst(_dataUri, '');
    if (text.startsWith('"') && text.endsWith('"') && text.length > 2) {
      text = text.substring(1, text.length - 1);
    }
    if (!(text.startsWith('/9j/') || // JPEG
        text.startsWith('iVBOR') || // PNG
        text.startsWith('R0lG') || // GIF
        text.startsWith('UklGR'))) {
      return null;
    }
    try {
      final bytes = base64Decode(text.replaceAll(RegExp(r'\s'), ''));
      final f = format(bytes);
      return f == null ? null : PayloadImage(f, bytes, base64: true);
    } on FormatException {
      return null;
    }
  }
}
