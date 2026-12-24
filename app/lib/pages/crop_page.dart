import '../i18n.dart';

import 'package:material_ui/material_ui.dart';

import '../services/app_storage.dart';
import '../services/area_unit.dart';
import '../services/crop_catalogue.dart';
import '../services/gardens.dart';
import '../theme.dart';
import '../widgets/app_header.dart';
import '../widgets/confirm_delete.dart';
import '../widgets/current_weather.dart' show WeatherScope;
import '../widgets/garden_card.dart';
import 'crop_catalogue_page.dart';
import 'cyprus_map_page.dart';

/// The name under which [crop] is already on the farm, in either language.
String? _savedName(String crop) {
  final known = findCrop(crop);
  for (final row in AppStorage.farmCrops) {
    final name = row['name'] as String;
    if (foldName(name) == foldName(crop) ||
        (known != null && findCrop(name) == known)) {
      return name;
    }
  }
  return null;
}

bool isOnFarm(String crop) => _savedName(crop) != null;

/// Asks for a crop name and area and saves it to the farm. [name] pre-fills
/// the name, e.g. when adding a crop from the Cyprus map.
Future<void> addCrop(BuildContext context, {String? name}) async {
  final result = await showDialog<Map<String, dynamic>>(
    context: context,
    builder: (_) => _AddCropDialog(initialName: name),
  );
  if (result == null || !context.mounted) return;
  await AppStorage.perform(context, () async {
    final typed = result['name'] as String;
    final saved = _savedName(typed);
    final exists = saved != null;
    final name = saved ?? typed;
    await AppStorage.upsertCrop(name, result['hectares']);
    // Follow the garden if this crop already had a place.
    if (gardenPlace(name) case final place?) await selectPlace(place);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(exists ? 'Crop area updated' : 'Crop added'),
          ),
        ),
      );
    }
  });
}

class CropPage extends StatelessWidget {
  const CropPage({super.key});
  static const alternatives = ['Cabbage', 'Mandarin', 'Lemon', 'Tomato'];

  Future<void> _delete(BuildContext context, String crop) async {
    final confirmed = await confirmDelete(
      context,
      context.trFill(
        'Delete {crop}? Its area and garden location are removed. Calendar entries stay.',
        {'crop': context.tr(crop)},
      ),
    );
    if (!confirmed || !context.mounted) return;
    await AppStorage.perform(context, () => deleteCrop(crop));
  }

  Future<void> _plan(BuildContext context, String crop, String category) async {
    final today = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: DateUtils.dateOnly(today),
      lastDate: DateTime(today.year + 10, 12, 31),
      helpText:
          '${context.tr('Plan')} · ${context.tr(category)} · ${context.tr(crop)}',
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null || !context.mounted) return;
    int? reduction;
    if (category == 'Irrigation') {
      var percent = 0;
      reduction = await showDialog<int>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (ctx, update) => AlertDialog(
            title: Text(ctx.tr('Planned irrigation reduction')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$percent%'),
                Slider(
                  value: percent.toDouble(),
                  max: 100,
                  divisions: 20,
                  onChanged: (value) => update(() {
                    percent = value.round();
                  }),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(ctx.tr('Cancel')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, percent),
                child: Text(ctx.tr('Save')),
              ),
            ],
          ),
        ),
      );
      if (reduction == null || !context.mounted) return;
    }
    await AppStorage.perform(context, () async {
      await AppStorage.addEvent(date, {
        'title': '$category • $crop',
        'category': category,
        'crop': crop,
        'minutes': time.hour * 60 + time.minute,
        'notes': reduction == null
            ? ''
            : '${context.tr('Planned irrigation reduction')}: $reduction%',
        if (reduction != null) 'reductionPercent': reduction,
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('Saved to your farm calendar'))),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      children: [
        AppHeader(),
        Expanded(
          child: ValueListenableBuilder<int>(
            valueListenable: AppStorage.changed,
            builder: (context, _, child) {
              final crops = AppStorage.farmCrops;
              final names = crops.map((r) => r['name'] as String).toList();
              final saved = AppStorage.loadSelectedCrop();
              final active =
                  names.contains(saved) || alternatives.contains(saved)
                  ? saved
                  : names.firstOrNull;
              final crop = crops.where((r) => r['name'] == active).firstOrNull;
              final hectares = crop?['hectares'] as double?;
              return ListView(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  if (active != null)
                    Container(
                      padding: EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF5E9A3A), FarmColors.forestLight],
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Icon(
                              Icons.eco,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.tr(active),
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  hectares == null
                                      ? context.tr('Alternative crop')
                                      : AreaUnit.current.format(
                                          hectares,
                                          Localizations.localeOf(context)
                                              .languageCode,
                                        ),
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (hectares != null)
                            IconButton(
                              tooltip: context.tr('Delete crop'),
                              color: Colors.white,
                              icon: Icon(Icons.delete_outline),
                              onPressed: () => _delete(context, active),
                            ),
                        ],
                      ),
                    ),
                  SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final name in names)
                        ChoiceChip(
                          label: Text(context.tr(name)),
                          selected: name == active,
                          onSelected: (_) => AppStorage.perform(
                            context,
                            () => selectCrop(name),
                          ),
                        ),
                    ],
                  ),
                  if (active != null && hectares != null) ...[
                    SizedBox(height: 6),
                    GardenPlaceCard(crop: active),
                    if (WeatherScope.maybeOf(context) case final weather?)
                      WaterBudgetCard(
                        crop: active,
                        hectares: hectares,
                        weather: weather,
                      ),
                  ],
                  if (active != null) ...[
                    SectionLabel(context.tr('Farm calendar')),
                    Card(
                      child: Column(
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
                            child: Text(
                              context.tr(
                                'Plan work on this device. Android phones get a reminder one hour before, unless reminders are off in Profile. Entries do not control equipment.',
                              ),
                              style: TextStyle(
                                color: context.farm.muted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          for (final (category, icon, color) in [
                            ('Pruning', Icons.content_cut, Color(0xFFB0BEC5)),
                            (
                              'Irrigation',
                              Icons.water_drop,
                              context.farm.water,
                            ),
                            ('Frost check', Icons.ac_unit, Color(0xFF9BCFF5)),
                            (
                              'Harvest',
                              Icons.agriculture,
                              context.farm.caution,
                            ),
                          ])
                            ListTile(
                              leading: IconBadge(icon, color: color),
                              title: Text(
                                '${context.tr('Plan')} ${context.tr(category).toLowerCase()}',
                                style: TextStyle(fontWeight: FontWeight.w500),
                              ),
                              trailing: Icon(
                                Icons.chevron_right,
                                color: context.farm.muted,
                              ),
                              onTap: () => _plan(context, active, category),
                            ),
                        ],
                      ),
                    ),
                  ],
                  SectionLabel(context.tr('Explore other crops')),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final name in alternatives.where(
                        (n) => !names.contains(n),
                      ))
                        ActionChip(
                          label: Text(context.tr(name)),
                          onPressed: () => AppStorage.perform(
                            context,
                            () => selectCrop(name),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 12),
                  Card(
                    child: ListTile(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      leading: IconBadge(Icons.menu_book_outlined),
                      title: Text(
                        context.tr('Crop catalogue'),
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        context.trFill(
                          '{n} crops grown in Cyprus, by category',
                          {'n': '${cropCatalogue.length}'},
                        ),
                      ),
                      trailing: Icon(
                        Icons.chevron_right,
                        color: context.farm.muted,
                      ),
                      onTap: () => openCropCatalogue(context),
                    ),
                  ),
                  SizedBox(height: 8),
                  Card(
                    child: ListTile(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      leading: IconBadge(Icons.map_outlined),
                      title: Text(
                        context.tr('Cyprus crop map'),
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        context.tr('Which crops suit which region'),
                      ),
                      trailing: Icon(
                        Icons.chevron_right,
                        color: context.farm.muted,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => CyprusMapPage()),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => addCrop(context),
              icon: Icon(Icons.add),
              label: Text(context.tr('Add New Crop')),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Dialog for adding a crop. Owns its controllers so they are disposed only
/// after the dialog is fully closed. The area is typed in the chosen unit.
/// Returns `{'name': String, 'hectares': double}`.
class _AddCropDialog extends StatefulWidget {
  const _AddCropDialog({this.initialName});
  final String? initialName;

  @override
  State<_AddCropDialog> createState() => _AddCropDialogState();
}

class _AddCropDialogState extends State<_AddCropDialog> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.initialName == null ? null : context.tr(widget.initialName!),
  );
  final TextEditingController _areaController = TextEditingController();
  String? _nameError;
  String? _areaError;

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    // Accept both "2.5" and "2,5".
    final area = double.tryParse(
      _areaController.text.trim().replaceAll(',', '.'),
    );
    setState(() {
      _nameError = name.isEmpty ? context.tr('Please enter a crop name') : null;
      _areaError = (area == null || !area.isFinite || area <= 0)
          ? context.tr('Please enter a valid area')
          : null;
    });
    if (_nameError != null || _areaError != null) return;
    // Save a known crop under its English name so it is translated in every
    // language.
    final saved = findCrop(name)?.name ?? name;
    Navigator.of(context)
        .pop({'name': saved, 'hectares': AreaUnit.current.toHectares(area!)});
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr('Add New Crop')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: context.tr('Crop Name'),
                errorText: _nameError,
              ),
            ),
            if (widget.initialName == null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  icon: Icon(Icons.menu_book_outlined, size: 18),
                  label: Text(context.tr('Choose from the catalogue')),
                  onPressed: () {
                    final navigator = Navigator.of(context);
                    navigator.pop();
                    openCropCatalogue(navigator.context);
                  },
                ),
              ),
            SizedBox(height: 16),
            TextField(
              controller: _areaController,
              decoration: InputDecoration(
                hintText: context.tr(AreaUnit.current.fieldName),
                errorText: _areaError,
              ),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          child: Text(context.tr('Cancel')),
          onPressed: () => Navigator.of(context).pop(),
        ),
        ElevatedButton(onPressed: _submit, child: Text(context.tr('Add'))),
      ],
    );
  }
}
