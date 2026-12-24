import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'matches.dart';

/// What came of tapping Set Reminder.
enum ReminderResult { set, removed, notificationsOff, tooLate, failed }

/// Reminders for upcoming matches: Android shows a notification ten minutes before the start,
/// or at the start when that is closer. Android keeps them, so they work with the app closed.
class MatchReminders extends ChangeNotifier {
  static const _channel = MethodChannel('piqx/reminders');

  /// Match id to the start time it's set for.
  Map<String, DateTime> _starts = const {};

  bool isSet(String matchId) => _starts.containsKey(matchId);

  /// Reads the reminders still to come, and brings them in line with [matches]: a new start
  /// time moves the reminder, and a match that has started or been called off drops it.
  Future<void> sync(List<Match> matches) async {
    try {
      await _load();
      for (final m in matches) {
        final set = _starts[m.id];
        final start = m.startTime;
        if (set == null || start == null) continue;
        if (m.status != MatchStatus.upcoming) {
          await _channel.invokeMethod<void>('cancel', {'id': m.id});
        } else if (!start.isAtSameMomentAs(set) && start.isAfter(DateTime.now())) {
          await _set(m, start);
        }
      }
      await _load();
    } catch (_) {
      // Not on Android: no reminders.
    }
  }

  /// Sets the reminder for [match], or removes it when it's set. Asks for permission to show
  /// notifications the first time.
  Future<ReminderResult> toggle(Match match) async {
    try {
      if (isSet(match.id)) {
        await _channel.invokeMethod<void>('cancel', {'id': match.id});
        await _load();
        return ReminderResult.removed;
      }
      final start = match.startTime;
      if (start == null || !start.isAfter(DateTime.now())) return ReminderResult.tooLate;
      final allowed = await _channel.invokeMethod<bool>('requestPermission') ?? false;
      if (!allowed) return ReminderResult.notificationsOff;
      await _set(match, start);
      await _load();
      return ReminderResult.set;
    } catch (_) {
      return ReminderResult.failed;
    }
  }

  Future<void> _set(Match m, DateTime start) => _channel.invokeMethod<void>('set', {
        'id': m.id,
        'title': '${m.home.name} vs ${m.away.name}',
        'league': m.league,
        'start': start.millisecondsSinceEpoch,
      });

  Future<void> _load() async {
    final saved = await _channel.invokeMapMethod<String, int>('list') ?? const {};
    final starts = saved.map((id, ms) => MapEntry(id, DateTime.fromMillisecondsSinceEpoch(ms)));
    if (mapEquals(starts, _starts)) return;
    _starts = starts;
    notifyListeners();
  }
}
