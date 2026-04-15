import 'package:intl/intl.dart';

class TimeUtils {
  TimeUtils._();

  static String formatMessageTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (_isSameDay(dateTime, now)) return DateFormat.Hm().format(dateTime);
    if (_isSameDay(dateTime, now.subtract(const Duration(days: 1)))) {
      return 'Yesterday';
    }
    if (diff.inDays < 7) return DateFormat.E().format(dateTime);
    return DateFormat.MMMd().format(dateTime);
  }

  static String formatChatTimestamp(DateTime dateTime) {
    return DateFormat.Hm().format(dateTime);
  }

  static String formatDateSeparator(DateTime dateTime) {
    final now = DateTime.now();
    if (_isSameDay(dateTime, now)) return 'Today';
    if (_isSameDay(dateTime, now.subtract(const Duration(days: 1)))) {
      return 'Yesterday';
    }
    return DateFormat.yMMMd().format(dateTime);
  }

  static String formatDuration(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes.remainder(60)}m';
    }
    if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m ${duration.inSeconds.remainder(60)}s';
    }
    return '${duration.inSeconds}s';
  }

  static String estimateTimeRemaining(int bytesRemaining, double speed) {
    if (speed <= 0) return '∞';
    final seconds = bytesRemaining / speed;
    return formatDuration(Duration(seconds: seconds.ceil()));
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
