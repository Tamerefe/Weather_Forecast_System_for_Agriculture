import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../services/app_storage.dart';
import '../services/cyprus_regions.dart';
import '../theme.dart';
import 'crop_page.dart';

/// Schematic map of Cyprus with farming regions and the crops grown there.
class CyprusMapPage extends StatefulWidget {
  const CyprusMapPage({super.key});

  @override
  State<CyprusMapPage> createState() => _CyprusMapPageState();
}

class _CyprusMapPageState extends State<CyprusMapPage> {
  var _selected = 0;

  @override
  Widget build(BuildContext context) {
    final region = cyprusRegions[_selected];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Cyprus crop map'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(
            context.tr('Tap a region to see crops commonly grown there.'),
            style: TextStyle(color: context.farm.muted, fontSize: 13),
          ),
          SizedBox(height: 10),
          Card(
            child: Padding(
              padding: EdgeInsets.all(8),
              child: Column(
                children: [
                  CyprusMap(
                    selected: _selected,
                    onSelect: (i) => setState(() => _selected = i),
                  ),
                  SizedBox(height: 10),
                  // The same choice as the markers, with names to read.
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      for (var i = 0; i < cyprusRegions.length; i++)
                        ExcludeSemantics(
                          child: ChoiceChip(
                            label: Text(context.tr(cyprusRegions[i].name)),
                            selected: i == _selected,
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => setState(() => _selected = i),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 4),
                ],
              ),
            ),
          ),
          SizedBox(height: 6),
          Card(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: ValueListenableBuilder<int>(
                valueListenable: AppStorage.changed,
                builder: (context, _, child) {
                  final mine = {
                    for (final c in AppStorage.farmCrops)
                      (c['name'] as String).toLowerCase(),
                  };
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconBadge(Icons.place, color: context.farm.leaf),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              context.tr(region.name),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 10),
                      Text(
                        context.tr(region.summary),
                        style: TextStyle(color: context.farm.muted),
                      ),
                      SizedBox(height: 8),
                      for (final crop in region.crops)
                        _CropRow(
                          crop: crop,
                          added:
                              mine.contains(crop.name.toLowerCase()) ||
                              mine.contains(
                                context.tr(crop.name).toLowerCase(),
                              ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          SizedBox(height: 8),
          Text(
            context.tr(
              'General regional information on a simplified map. Soil, water and local conditions decide what grows well on your plot; check with your agriculture office.',
            ),
            style: TextStyle(color: context.farm.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _CropRow extends StatelessWidget {
  const _CropRow({required this.crop, required this.added});
  final RegionCrop crop;
  final bool added;

  @override
  Widget build(BuildContext context) {
    final drops = crop.water.index + 1;
    final water = context.tr(switch (crop.water) {
      WaterNeed.low => 'Low water need',
      WaterNeed.medium => 'Medium water need',
      WaterNeed.high => 'High water need',
    });
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: IconBadge(Icons.eco, color: context.farm.leaf),
      title: Text(
        context.tr(crop.name),
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Semantics(
        label: water,
        excludeSemantics: true,
        child: Row(
          children: [
            for (var i = 0; i < 3; i++)
              Icon(
                Icons.water_drop,
                size: 14,
                color: i < drops ? context.farm.water : context.farm.line,
              ),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                water,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: context.farm.muted, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
      trailing: added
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
}

/// The island outline with one tappable marker per region.
class CyprusMap extends StatelessWidget {
  const CyprusMap({super.key, required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;

  // Degrees of longitude are shorter than degrees of latitude at 35° N.
  static final _lonScale = math.cos(35.1 * math.pi / 180);
  static double get aspect =>
      (cyprusEast - cyprusWest) * _lonScale / (cyprusNorth - cyprusSouth);

  static Offset project(double lon, double lat, Size size) => Offset(
    (lon - cyprusWest) / (cyprusEast - cyprusWest) * size.width,
    (cyprusNorth - lat) / (cyprusNorth - cyprusSouth) * size.height,
  );

  @override
  Widget build(BuildContext context) {
    final names = [for (final r in cyprusRegions) context.tr(r.name)];
    return AspectRatio(
      aspectRatio: aspect,
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final points = [
            for (final r in cyprusRegions) project(r.lon, r.lat, size),
          ];
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _IslandPainter(
                    land: context.farm.soft,
                    coast: context.farm.leaf,
                    sea: context.farm.water.withValues(alpha: 0.10),
                  ),
                ),
              ),
              for (var i = 0; i < cyprusRegions.length; i++)
                _Marker(
                  at: points[i],
                  label: names[i],
                  selected: i == selected,
                  onTap: () => onSelect(i),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Marker extends StatelessWidget {
  const _Marker({
    required this.at,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final Offset at;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  static const _hit = 44.0;

  @override
  Widget build(BuildContext context) {
    final dot = selected ? 18.0 : 13.0;
    return Positioned(
      left: at.dx - _hit / 2,
      top: at.dy - _hit / 2,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: _hit,
            height: _hit,
            child: Center(
              child: AnimatedContainer(
                duration: Duration(milliseconds: 180),
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  color: selected ? FarmColors.sun : context.farm.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.farm.surface, width: 2.5),
                  boxShadow: [
                    if (selected)
                      BoxShadow(
                        color: FarmColors.sun.withValues(alpha: 0.5),
                        blurRadius: 10,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IslandPainter extends CustomPainter {
  _IslandPainter({required this.land, required this.coast, required this.sea});
  final Color land, coast, sea;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(14)),
      Paint()..color = sea,
    );
    final pts = [
      for (final (lon, lat) in cyprusOutline) CyprusMap.project(lon, lat, size),
    ];
    // Smooth the outline by curving through the midpoints of its edges.
    final path = Path();
    Offset mid(int i) => (pts[i % pts.length] + pts[(i + 1) % pts.length]) / 2;
    path.moveTo(mid(0).dx, mid(0).dy);
    for (var i = 1; i <= pts.length; i++) {
      final p = pts[i % pts.length];
      final m = mid(i);
      path.quadraticBezierTo(p.dx, p.dy, m.dx, m.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = land);
    canvas.drawPath(
      path,
      Paint()
        ..color = coast
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_IslandPainter old) =>
      old.land != land || old.coast != coast || old.sea != sea;
}
