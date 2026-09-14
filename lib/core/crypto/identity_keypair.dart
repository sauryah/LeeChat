import 'dart:typed_data';

class IdentityKeyPair {
  final Uint8List publicKeyBytes;
  final Uint8List privateSeedBytes;
  final String peerId;

  const IdentityKeyPair({
    required this.publicKeyBytes,
    required this.privateSeedBytes,
    required this.peerId,
  });

  String get publicKeyHex => _bytesToHex(publicKeyBytes);
  String get privateSeedHex => _bytesToHex(privateSeedBytes);

  static String _bytesToHex(List<int> bytes) {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static Uint8List hexToBytes(String hex) {
    final clean = hex.replaceAll(' ', '').replaceAll(':', '');
    final result = Uint8List(clean.length ~/ 2);
    for (var i = 0; i < clean.length; i += 2) {
      result[i ~/ 2] = int.parse(clean.substring(i, i + 2), radix: 16);
    }
    return result;
  }
}
