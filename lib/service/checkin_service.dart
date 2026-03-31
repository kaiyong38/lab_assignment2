import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class CheckInService {
  static const String _historyKey = 'participation_history';

  static Future<void> addParticipation({
    required String fairName,
    required int points,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> history = prefs.getStringList(_historyKey) ?? [];

    final String formattedTime =
        DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

    final String entry = jsonEncode({
      'fairName': fairName,
      'points': points,
      'timestamp': formattedTime,
    });

    history.add(entry);
    await prefs.setStringList(_historyKey, history);
  }

  static Future<List<Map<String, dynamic>>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> history = prefs.getStringList(_historyKey) ?? [];

    return history
        .map((item) => jsonDecode(item) as Map<String, dynamic>)
        .toList()
        .reversed
        .toList();
  }

  static Future<int> getTotalPoints() async {
    final history = await getHistory();
    int total = 0;
    for (final entry in history) {
      total += (entry['points'] as int? ?? 0);
    }
    return total;
  }
}