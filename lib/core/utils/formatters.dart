import 'package:intl/intl.dart';

class Formatters {
  static String formatTimestamp(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDay = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (today == messageDay) {
      return DateFormat('h:mm a').format(dateTime);
    } else if (today.subtract(const Duration(days: 1)) == messageDay) {
      return 'Yesterday';
    } else if (now.difference(dateTime).inDays < 7) {
      return DateFormat('EEE').format(dateTime);
    } else {
      return DateFormat('MMM d, y').format(dateTime);
    }
  }

  static String formatDetailedTime(DateTime dateTime) {
    return DateFormat('h:mm a').format(dateTime);
  }

  static String formatPeerIdShort(String peerId) {
    if (peerId.length <= 14) return peerId;
    return '${peerId.substring(0, 8)}...${peerId.substring(peerId.length - 6)}';
  }

  static String formatFingerprint(String publicKeyHex) {
    // Break into groups of 4 characters: AAAA BBBB CCCC ...
    final clean = publicKeyHex.replaceAll(' ', '').toUpperCase();
    final buffer = StringBuffer();
    for (var i = 0; i < clean.length; i += 4) {
      if (i > 0) buffer.write(' ');
      final end = (i + 4 < clean.length) ? i + 4 : clean.length;
      buffer.write(clean.substring(i, end));
    }
    return buffer.toString();
  }
}
