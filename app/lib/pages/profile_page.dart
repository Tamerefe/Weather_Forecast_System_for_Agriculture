import '../i18n.dart';

import 'package:material_ui/material_ui.dart';

import '../services/app_storage.dart';
import '../services/area_unit.dart';
import '../services/event_reminders.dart';
import '../services/frost_alerts.dart';
import '../theme.dart';
import '../widgets/app_header.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  Future<void> _chooseAreaUnit(BuildContext context) async {
    final unit = await showDialog<AreaUnit>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(ctx.tr('Area unit')),
        children: [
          for (final unit in AreaUnit.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, unit),
              child: Text(ctx.tr(unit.label)),
            ),
        ],
      ),
    );
    if (unit == null || !context.mounted) return;
    await AppStorage.perform(context, () => AppStorage.saveAreaUnit(unit.name));
  }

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
          AppHeader(),
          Expanded(
            child: ValueListenableBuilder<int>(
              valueListenable: AppStorage.changed,
              builder: (context, _, child) {
                final crops = AppStorage.farmCrops;
                final area = crops.fold<double>(0, (n, r) => n + r['hectares']);
                final value = TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: context.farm.accent,
                );
                final name = AppStorage.profileName.trim();
                return ListView(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    Card(
                      child: ListTile(
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: CircleAvatar(
                          radius: 26,
                          backgroundColor: context.farm.leaf,
                          foregroundColor: context.farm.background,
                          child: Text(
                            name.isEmpty ? '?' : name[0].toUpperCase(),
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        title: Text(
                          AppStorage.profileName,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(context.tr('Local farm profile')),
                        trailing: IconButton.filledTonal(
                          icon: Icon(Icons.edit_outlined),
                          tooltip: context.tr('Edit profile'),
                          onPressed: () => _edit(context),
                        ),
                      ),
                    ),
                    SectionLabel(context.tr('Farm')),
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading: IconBadge(
                              Icons.eco,
                              color: context.farm.leaf,
                            ),
                            title: Text(context.tr('Crops')),
                            trailing: Text('${crops.length}', style: value),
                          ),
                          ListTile(
                            leading: IconBadge(
                              Icons.square_foot,
                              color: context.farm.caution,
                            ),
                            title: Text(context.tr('Planted area')),
                            trailing: Text(
                              AreaUnit.current.format(
                                area,
                                Localizations.localeOf(context).languageCode,
                              ),
                              style: value,
                            ),
                          ),
                          ListTile(
                            leading: IconBadge(
                              Icons.event_note,
                              color: context.farm.water,
                            ),
                            title: Text(context.tr('Calendar entries')),
                            trailing: Text(
                              '${AppStorage.loadEvents().values.fold<int>(0, (count, rows) => count + rows.length)}',
                              style: value,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SectionLabel(context.tr('Settings')),
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading: IconBadge(Icons.translate),
                            title: Text(context.tr('Language')),
                            trailing: DropdownButton<String>(
                              value: AppStorage.language,
                              underline: SizedBox.shrink(),
                              borderRadius: BorderRadius.circular(14),
                              dropdownColor: context.farm.surface,
                              items: [
                                DropdownMenuItem(
                                  value: 'en',
                                  child: Text('English'),
                                ),
                                DropdownMenuItem(
                                  value: 'tr',
                                  child: Text('Türkçe'),
                                ),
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
                          ListTile(
                            leading: IconBadge(
                              Icons.dark_mode_outlined,
                              color: context.farm.caution,
                            ),
                            title: Text(context.tr('Theme')),
                            trailing: DropdownButton<String>(
                              value: AppStorage.themeMode,
                              underline: SizedBox.shrink(),
                              borderRadius: BorderRadius.circular(14),
                              dropdownColor: context.farm.surface,
                              items: [
                                for (final (value, label) in [
                                  ('system', 'System'),
                                  ('light', 'Light'),
                                  ('dark', 'Dark'),
                                ])
                                  DropdownMenuItem(
                                    value: value,
                                    child: Text(context.tr(label)),
                                  ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  AppStorage.perform(
                                    context,
                                    () => AppStorage.saveThemeMode(value),
                                  );
                                }
                              },
                            ),
                          ),
                          ListTile(
                            leading: IconBadge(
                              Icons.square_foot,
                              color: context.farm.leaf,
                            ),
                            title: Text(context.tr('Area unit')),
                            subtitle: Text(context.tr(AreaUnit.current.label)),
                            trailing: Icon(
                              Icons.expand_more,
                              color: context.farm.muted,
                            ),
                            onTap: () => _chooseAreaUnit(context),
                          ),
                          SwitchListTile(
                            secondary: IconBadge(
                              Icons.notifications_none_rounded,
                              color: context.farm.caution,
                            ),
                            title: Text(context.tr('Calendar reminders')),
                            subtitle: eventRemindersSupported
                                ? Text(
                                    context.tr(
                                      'A notification one hour before each farm event',
                                    ),
                                  )
                                : null,
                            value: AppStorage.loadNotificationsEnabled(),
                            onChanged: (v) => AppStorage.perform(
                              context,
                              () => AppStorage.saveNotificationsEnabled(v),
                            ),
                          ),
                          if (frostAlertsSupported)
                            for (final (icon, title, detail, on, change) in [
                              (
                                Icons.ac_unit,
                                'Frost alerts',
                                'Background check every few hours for your gardens',
                                AppStorage.frostAlertsEnabled,
                                setFrostAlerts,
                              ),
                              (
                                Icons.umbrella_outlined,
                                'Irrigation rain alerts',
                                'Suggests postponing planned irrigation when rain is expected',
                                AppStorage.rainAlertsEnabled,
                                setRainAlerts,
                              ),
                            ])
                              SwitchListTile(
                                secondary: IconBadge(
                                  icon,
                                  color: context.farm.water,
                                ),
                                title: Text(context.tr(title)),
                                subtitle: Text(context.tr(detail)),
                                value: on,
                                onChanged: (v) =>
                                    AppStorage.perform(context, () async {
                                      final allowed = await change(v);
                                      if (!allowed && context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              context.tr(
                                                'Notifications are not allowed',
                                              ),
                                            ),
                                          ),
                                        );
                                      }
                                    }),
                              ),
                          ExpansionTile(
                            leading: IconBadge(
                              Icons.help_outline,
                              color: context.farm.muted,
                            ),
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
                      ),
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
