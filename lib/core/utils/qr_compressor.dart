import 'dart:convert';
import 'dart:io';

class QrCompressor {
  static const String compressedPrefix = 'LEE_Z:';

  /// Compresses a JSON string using zlib deflate and base64 encoding if it reduces size.
  static String compress(String input) {
    try {
      final bytes = utf8.encode(input);
      // Only compress if input is somewhat long
      if (bytes.length < 128) {
        return input;
      }
      final compressedBytes = zlib.encode(bytes);
      final base64String = base64Url.encode(compressedBytes);
      final result = '$compressedPrefix$base64String';
      // Return compressed if shorter, else return raw
      return result.length < input.length ? result : input;
    } catch (_) {
      return input;
    }
  }

  /// Decompresses a string if it has the compressed prefix, otherwise returns it raw.
  static String decompress(String input) {
    if (input.startsWith(compressedPrefix)) {
      try {
        final b64 = input.substring(compressedPrefix.length);
        final compressedBytes = base64Url.decode(b64);
        final decompressedBytes = zlib.decode(compressedBytes);
        return utf8.decode(decompressedBytes);
      } catch (e) {
        throw FormatException('Failed to decompress QR payload: $e');
      }
    }
    return input;
  }
}
