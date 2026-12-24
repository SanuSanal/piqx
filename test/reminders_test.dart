import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piqx/data/matches.dart';
import 'package:piqx/data/reminders.dart';

Match match(DateTime? start, {MatchStatus status = MatchStatus.upcoming}) => Match(
      id: 'football-1',
      sport: Sport.football,
      league: 'La Liga',
      venue: 'Camp Nou',
      status: status,
      statusLabel: '',
      home: const Team('Barcelona', 'FCB'),
      away: const Team('Atlético Madrid', 'ATM'),
      footerNote: '',
      startTime: start,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('piqx/reminders');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  // Stands in for the Android side.
  late Map<String, int> saved;
  late bool allowed;
  Map? lastSet;

  final soon = DateTime.fromMillisecondsSinceEpoch(
    DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch,
  );

  setUp(() {
    saved = {};
    allowed = true;
    lastSet = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'list':
          return Map.of(saved);
        case 'requestPermission':
          return allowed;
        case 'set':
          lastSet = call.arguments as Map;
          saved[lastSet!['id'] as String] = lastSet!['start'] as int;
        case 'cancel':
          saved.remove((call.arguments as Map)['id']);
      }
      return null;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('sets a reminder, then removes it', () async {
    final reminders = MatchReminders();
    expect(await reminders.toggle(match(soon)), ReminderResult.set);
    expect(reminders.isSet('football-1'), isTrue);
    expect(lastSet, {
      'id': 'football-1',
      'title': 'Barcelona vs Atlético Madrid',
      'league': 'La Liga',
      'start': soon.millisecondsSinceEpoch,
    });

    expect(await reminders.toggle(match(soon)), ReminderResult.removed);
    expect(reminders.isSet('football-1'), isFalse);
    expect(saved, isEmpty);
  });

  test('sets nothing when notifications are off or the start has passed', () async {
    final reminders = MatchReminders();
    allowed = false;
    expect(await reminders.toggle(match(soon)), ReminderResult.notificationsOff);
    allowed = true;
    final past = DateTime.now().subtract(const Duration(minutes: 1));
    expect(await reminders.toggle(match(past)), ReminderResult.tooLate);
    expect(await reminders.toggle(match(null)), ReminderResult.tooLate);
    expect(saved, isEmpty);
  });

  test('a new launch shows the reminders Android kept', () async {
    saved['football-1'] = soon.millisecondsSinceEpoch;
    final reminders = MatchReminders();
    await reminders.sync(const []);
    expect(reminders.isSet('football-1'), isTrue);
  });

  test('follows a changed kick-off', () async {
    final reminders = MatchReminders();
    await reminders.toggle(match(soon));
    final later = soon.add(const Duration(hours: 1));
    await reminders.sync([match(later)]);
    expect(saved['football-1'], later.millisecondsSinceEpoch);
  });

  test('drops a match that is no longer upcoming', () async {
    final reminders = MatchReminders();
    await reminders.toggle(match(soon));
    await reminders.sync([match(soon, status: MatchStatus.finished)]);
    expect(reminders.isSet('football-1'), isFalse);
    expect(saved, isEmpty);
  });

  test('fails quietly where there is no Android side', () async {
    messenger.setMockMethodCallHandler(channel, null);
    final reminders = MatchReminders();
    await reminders.sync([match(soon)]);
    expect(await reminders.toggle(match(soon)), ReminderResult.failed);
  });
}
