import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../services/app_storage.dart';
import '../services/crop_catalogue.dart';
import '../services/farm_advice.dart';
import '../theme.dart';
import 'crop_page.dart';
import 'cyprus_map_page.dart' show SeasonLine;

Future<void> openCropCatalogue(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const CropCataloguePage()));

/// Crops grown in Cyprus by category, with a search.
class CropCataloguePage extends StatefulWidget {
  const CropCataloguePage({super.key});

  @override
  State<CropCataloguePage> createState() => _CropCataloguePageState();
}

class _CropCataloguePageState extends State<CropCataloguePage> {
  String _query = '';

  bool _matches(Crop crop) => [
    crop.name,
    crop.turkish,
    ...crop.aliases,
  ].any((name) => foldName(name).contains(_query));

  @override
  Widget build(BuildContext context) {
    final groups = {
      for (final category in CropCategory.values)
        category: [
          for (final crop in cropCatalogue)
            if (crop.category == category && _matches(crop)) crop,
        ],
    }..removeWhere((_, crops) => crops.isEmpty);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Crop catalogue'))),
      body: ValueListenableBuilder<int>(
        valueListenable: AppStorage.changed,
        builder: (context, _, child) => ListView(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: context.tr('Search crops'),
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (text) => setState(() => _query = foldName(text)),
            ),
            SizedBox(height: 12),
            if (groups.isEmpty)
              Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  context.tr(
                    'No crop found. You can still type any name with Add New Crop.',
                  ),
                ),
              ),
            for (final MapEntry(key: category, value: crops) in groups.entries)
              Card(
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  // A search opens every category that has a match.
                  key: ValueKey((category, _query.isEmpty)),
                  initiallyExpanded: _query.isNotEmpty,
                  shape: Border(),
                  leading: IconBadge(_icon(category)),
                  title: Text(
                    context.tr(category.label),
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: Text(
                    '${crops.length}',
                    style: TextStyle(color: context.farm.muted),
                  ),
                  children: [for (final crop in crops) _CropTile(crop)],
                ),
              ),
            SizedBox(height: 8),
            Text(
              context.tr(
                'Frost thresholds are rules of thumb. Months are shown only where a source for Cyprus was found.',
              ),
              style: TextStyle(color: context.farm.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _icon(CropCategory category) => switch (category) {
  CropCategory.citrus => Icons.circle_outlined,
  CropCategory.nuts => Icons.park_outlined,
  CropCategory.orchard => Icons.forest_outlined,
  CropCategory.subtropical => Icons.wb_sunny_outlined,
  CropCategory.summer => Icons.local_florist_outlined,
  CropCategory.winter => Icons.eco_outlined,
  CropCategory.roots => Icons.yard_outlined,
  CropCategory.legumes => Icons.grain,
  CropCategory.field => Icons.grass,
  CropCategory.herbs => Icons.spa_outlined,
};

class _CropTile extends StatelessWidget {
  const _CropTile(this.crop);
  final Crop crop;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(context.tr(crop.name)),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.trFill('Frost threshold {th} °C (approx.)', {
            'th': frostThresholdFor(crop.name).toStringAsFixed(0),
          }),
          style: TextStyle(color: context.farm.muted, fontSize: 12),
        ),
        if (crop.season case final season?) SeasonLine(season),
      ],
    ),
    trailing: isOnFarm(crop.name)
        ? Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Tooltip(
              message: context.tr('On your farm'),
              child: Icon(Icons.check_circle, color: context.farm.good),
            ),
          )
        : TextButton.icon(
            onPressed: () => addCrop(context, name: crop.name),
            icon: Icon(Icons.add, size: 18),
            label: Text(context.tr('Add')),
          ),
  );
}
