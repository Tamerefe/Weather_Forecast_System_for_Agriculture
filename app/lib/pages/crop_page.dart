import '../i18n.dart';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/app_storage.dart';
import '../widgets/app_header.dart';

class CropPage extends StatelessWidget {
  const CropPage({super.key});
  static const alternatives = ['Cabbage', 'Mandarin', 'Lemon', 'Tomato'];

  Future<void> _add(BuildContext context) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _AddCropDialog(),
    );
    if (result == null || !context.mounted) return;
    await AppStorage.perform(context, () async {
      final name = result['name'] as String;
      final exists = AppStorage.farmCrops.any(
        (crop) => (crop['name'] as String).toLowerCase() == name.toLowerCase(),
      );
      await AppStorage.upsertCrop(name, result['hectares']);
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
        const AppHeader(),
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
                padding: const EdgeInsets.all(16),
                children: [
                  if (active != null) ...[
                    Text(
                      context.tr(active),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text(
                      hectares == null
                          ? context.tr('Alternative crop')
                          : '${NumberFormat.decimalPattern(Localizations.localeOf(context).languageCode).format(hectares)} ${context.tr('hectares')}',
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final name in names)
                        ChoiceChip(
                          label: Text(context.tr(name)),
                          selected: name == active,
                          onSelected: (_) => AppStorage.perform(
                            context,
                            () => AppStorage.saveSelectedCrop(name),
                          ),
                        ),
                    ],
                  ),
                  if (active != null) ...[
                    const Divider(),
                    Text(
                      context.tr('Farm calendar'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      context.tr(
                        'Plan work on this device. Calendar entries do not trigger alarms or control equipment.',
                      ),
                    ),
                    for (final category in [
                      'Pruning',
                      'Irrigation',
                      'Frost check',
                      'Harvest',
                    ])
                      ListTile(
                        title: Text(
                          '${context.tr('Plan')} ${context.tr(category).toLowerCase()}',
                        ),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: () => _plan(context, active, category),
                      ),
                  ],
                  const Divider(),
                  Text(context.tr('Explore other crops')),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final name in alternatives.where(
                        (n) => !names.contains(n),
                      ))
                        ActionChip(
                          label: Text(context.tr(name)),
                          onPressed: () => AppStorage.perform(
                            context,
                            () => AppStorage.saveSelectedCrop(name),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: ElevatedButton.icon(
            onPressed: () => _add(context),
            icon: const Icon(Icons.add),
            label: Text(context.tr('Add New Crop')),
          ),
        ),
      ],
    ),
  );
}

/// Dialog for adding a crop. Owns its controllers so they are disposed only
/// after the dialog is fully closed. Returns `{'name': String, 'hectares': double}`.
class _AddCropDialog extends StatefulWidget {
  const _AddCropDialog();

  @override
  State<_AddCropDialog> createState() => _AddCropDialogState();
}

class _AddCropDialogState extends State<_AddCropDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _hectaresController = TextEditingController();
  String? _nameError;
  String? _hectaresError;

  @override
  void dispose() {
    _nameController.dispose();
    _hectaresController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    // Accept both "2.5" and "2,5".
    final hectares = double.tryParse(
      _hectaresController.text.trim().replaceAll(',', '.'),
    );
    setState(() {
      _nameError = name.isEmpty ? context.tr('Please enter a crop name') : null;
      _hectaresError = (hectares == null || !hectares.isFinite || hectares <= 0)
          ? context.tr('Please enter a valid area')
          : null;
    });
    if (_nameError != null || _hectaresError != null) return;
    Navigator.of(context).pop({'name': name, 'hectares': hectares});
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.grey.shade900,
      title: Text(
        context.tr('Add New Crop'),
        style: TextStyle(color: Colors.white),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: context.tr('Crop Name'),
                hintStyle: const TextStyle(color: Colors.grey),
                errorText: _nameError,
              ),
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _hectaresController,
              decoration: InputDecoration(
                hintText: context.tr('Hectares'),
                hintStyle: const TextStyle(color: Colors.grey),
                errorText: _hectaresError,
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: const TextStyle(color: Colors.white),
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
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          onPressed: _submit,
          child: Text(context.tr('Add')),
        ),
      ],
    );
  }
}
