import 'package:intl/intl.dart';

class PresenceFormatter {
  PresenceFormatter._();

  /// Returns "Online" if [isOnline] is true, otherwise a "Last seen ..." string.
  static String format({required bool isOnline, DateTime? lastSeen}) {
    if (isOnline) return 'Online';
    if (lastSeen == null) return '';

    final now = DateTime.now();
    final diff = now.difference(lastSeen);

    if (diff.inMinutes < 1) return 'Last seen just now';
    if (diff.inMinutes < 60) return 'Last seen ${diff.inMinutes}m ago';

    final today = DateTime(now.year, now.month, now.day);
    final seenDate = DateTime(lastSeen.year, lastSeen.month, lastSeen.day);

    if (seenDate == today) {
      return 'Last seen today at ${DateFormat('h:mm a').format(lastSeen)}';
    } else if (seenDate == today.subtract(const Duration(days: 1))) {
      return 'Last seen yesterday at ${DateFormat('h:mm a').format(lastSeen)}';
    } else if (now.difference(lastSeen).inDays < 7) {
      return 'Last seen ${DateFormat('EEEE').format(lastSeen)}';
    } else {
      return 'Last seen ${DateFormat('MMM d').format(lastSeen)}';
    }
  }
}
