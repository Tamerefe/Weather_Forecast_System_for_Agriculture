import '../i18n.dart';

import 'package:material_ui/material_ui.dart';

import 'app_storage.dart';

class NotificationPage extends StatelessWidget {
  const NotificationPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('Calendar reminders'))),
    body: ValueListenableBuilder<int>(
      valueListenable: AppStorage.changed,
      builder: (context, _, child) {
        if (!AppStorage.loadNotificationsEnabled()) {
          return Center(
            child: Text(context.tr('In-app reminders are turned off.')),
          );
        }
        final today = AppStorage.dayKey(DateTime.now());
        final events = AppStorage.loadEvents();
        final days = events.keys.where((d) => !d.isBefore(today)).toList()
          ..sort();
        if (days.isEmpty) {
          return Center(child: Text(context.tr('No upcoming farm events.')));
        }
        return ListView(
          children: [
            for (final day in days)
              for (final event in events[day]!)
                ListTile(
                  title: Text(
                    AppStorage.eventTitle(
                      Localizations.localeOf(context).languageCode,
                      event,
                    ),
                  ),
                  subtitle: Text(
                    '${MaterialLocalizations.of(context).formatMediumDate(day)} · ${AppStorage.eventTime(context, event)}',
                  ),
                ),
          ],
        );
      },
    ),
  );
}
