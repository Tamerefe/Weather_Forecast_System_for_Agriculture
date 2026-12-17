import 'package:flutter_test/flutter_test.dart';

import 'package:farmweatherapp/services/event_reminders.dart';

void main() {
  final now = DateTime(2026, 12, 17, 9, 0);
  Map<String, dynamic> event(String title, Object time) => {
    'title': title,
    'category': 'Harvest',
    if (time is int) 'minutes': time else 'time': time,
    'notes': '',
  };

  test('reminds one hour before upcoming events, nearest first', () {
    final reminders = upcomingReminders(
      {
        DateTime.utc(2026, 12, 18): [event('Olive harvest', 8 * 60)],
        DateTime.utc(2026, 12, 17): [event('Check drip lines', '16:30')],
      },
      now,
      'en',
    );
    expect(reminders.map((r) => r.at), [
      DateTime(2026, 12, 17, 15, 30),
      DateTime(2026, 12, 18, 7, 0),
    ]);
    expect(reminders.first.title, 'Check drip lines');
    expect(reminders.first.body, 'Starts at 16:30 · Harvest');
  });

  test('skips past reminders and unreadable times, speaks Turkish', () {
    final reminders = upcomingReminders(
      {
        DateTime.utc(2026, 12, 17): [
          event('Too soon', 9 * 60 + 30), // reminder time 08:30 has passed
          event('Broken', 'later'),
          event('Pruning', 12 * 60),
        ],
      },
      now,
      'tr',
    );
    expect(reminders.single.title, 'Pruning');
    expect(reminders.single.body, '12:00 başlıyor · Hasat');
  });

  test('keeps at most $maxReminders reminders', () {
    final reminders = upcomingReminders(
      {
        for (var d = 1; d <= 60; d++)
          DateTime.utc(2027, 1, 1).add(Duration(days: d)): [
            event('Day $d', 600),
          ],
      },
      now,
      'en',
    );
    expect(reminders, hasLength(maxReminders));
    expect(reminders.first.title, 'Day 1');
  });
}
