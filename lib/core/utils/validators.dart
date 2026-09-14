class Validators {
  static final RegExp _peerIdRegex = RegExp(r'^lee_[0-9a-fA-F]{32,64}$');
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  );

  static bool isValidPeerId(String? peerId) {
    if (peerId == null || peerId.isEmpty) return false;
    return _peerIdRegex.hasMatch(peerId);
  }

  static bool isValidUuid(String? uuid) {
    if (uuid == null || uuid.isEmpty) return false;
    return _uuidRegex.hasMatch(uuid);
  }

  static bool isValidDisplayName(String? name) {
    if (name == null) return false;
    final trimmed = name.trim();
    return trimmed.isNotEmpty && trimmed.length <= 50;
  }

  static bool isValidPublicKeyHex(String? hex) {
    if (hex == null || hex.isEmpty) return false;
    final clean = hex.replaceAll(' ', '').replaceAll(':', '');
    return RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(clean);
  }
}
