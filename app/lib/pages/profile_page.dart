import '../i18n.dart';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/app_storage.dart';
import '../services/frost_alerts.dart';
import '../widgets/app_header.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  Future<void> _edit(BuildContext context) async {
    var name = AppStorage.profileName;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('Edit profile')),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          decoration: InputDecoration(labelText: context.tr('Name')),
          onChanged: (s) => name = s,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('Cancel')),
          ),
          TextButton(
            onPressed: () {
              if (name.trim().isNotEmpty) Navigator.pop(ctx, name.trim());
            },
            child: Text(context.tr('Save')),
          ),
        ],
      ),
    );
    if (result != null && context.mounted) {
      await AppStorage.perform(context, () => AppStorage.saveName(result));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const AppHeader(),
          Expanded(
            child: ValueListenableBuilder<int>(
              valueListenable: AppStorage.changed,
              builder: (context, _, child) {
                final crops = AppStorage.farmCrops;
                final area = crops.fold<double>(0, (n, r) => n + r['hectares']);
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ListTile(
                      title: Text(AppStorage.profileName),
                      subtitle: Text(context.tr('Local farm profile')),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit),
                        tooltip: context.tr('Edit profile'),
                        onPressed: () => _edit(context),
                      ),
                    ),
                    ListTile(
                      title: Text(context.tr('Crops')),
                      trailing: Text('${crops.length}'),
                    ),
                    ListTile(
                      title: Text(context.tr('Planted area')),
                      trailing: Text(
                        '${NumberFormat.decimalPattern(Localizations.localeOf(context).languageCode).format(area)} ${context.tr('hectares')}',
                      ),
                    ),
                    ListTile(
                      title: Text(context.tr('Calendar entries')),
                      trailing: Text(
                        '${AppStorage.loadEvents().values.fold<int>(0, (count, rows) => count + rows.length)}',
                      ),
                    ),
                    ListTile(
                      title: Text(context.tr('Language')),
                      trailing: DropdownButton<String>(
                        value: AppStorage.language,
                        items: const [
                          DropdownMenuItem(value: 'en', child: Text('English')),
                          DropdownMenuItem(value: 'tr', child: Text('Türkçe')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            AppStorage.perform(
                              context,
                              () => AppStorage.saveLanguage(value),
                            );
                          }
                        },
                      ),
                    ),
                    SwitchListTile(
                      title: Text(context.tr('In-app calendar reminders')),
                      value: AppStorage.loadNotificationsEnabled(),
                      onChanged: (v) => AppStorage.perform(
                        context,
                        () => AppStorage.saveNotificationsEnabled(v),
                      ),
                    ),
                    if (frostAlertsSupported)
                      SwitchListTile(
                        title: Text(context.tr('Frost alerts')),
                        subtitle: Text(
                          context.tr(
                            'Background check every few hours for the selected place and crop',
                          ),
                        ),
                        value: AppStorage.frostAlertsEnabled,
                        onChanged: (v) => AppStorage.perform(context, () async {
                          final allowed = await setFrostAlerts(v);
                          if (!allowed && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  context.tr('Notifications are not allowed'),
                                ),
                              ),
                            );
                          }
                        }),
                      ),
                    ExpansionTile(
                      title: Text(context.tr('Help & Support')),
                      children: [
                        Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            context.tr(
                              'Choose a city on Dashboard. Add your crops and plan farm work on Crop. Open Weather to review or edit your calendar. Your profile and notes are saved on this device.',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
