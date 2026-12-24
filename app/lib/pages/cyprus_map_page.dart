import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../services/app_storage.dart';
import '../services/crop_catalogue.dart';
import '../services/crop_seasons.dart';
import '../services/cyprus_regions.dart';
import '../services/farm_advice.dart';
import '../services/weather_service.dart';
import '../theme.dart';
import '../widgets/current_weather.dart' show weatherIcon;
import 'crop_page.dart';

/// Schematic map of Cyprus with farming regions and the crops grown there.
class CyprusMapPage extends StatefulWidget {
  const CyprusMapPage({super.key, this.service, this.month});

  /// Can be injected in tests.
  final WeatherService? service;

  /// Month shown first in the season card; the current month by default.
  final int? month;

  @override
  State<CyprusMapPage> createState() => _CyprusMapPageState();
}

class _CyprusMapPageState extends State<CyprusMapPage> {
  var _selected = 0;
  late final _service = widget.service ?? WeatherService(offlineCopies: false);

  /// Weather of the regions opened so far.
  final _weather = <int, Future<_RegionWeather>>{};

  Future<_RegionWeather> _load(CyprusRegion region) async {
    final place = geoPlace(region.lat, region.lon);
    final (now, forecast) = await (
      _service.getWeather(place),
      _service.forecast(place),
    ).wait;
    final next48 = upcoming(forecast, DateTime.now(), 48);
    if (!now.success || next48.isEmpty) throw StateError('No region weather');
    return (now: now, next48: next48);
  }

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
              child: ListenableBuilder(
                listenable: AppStorage.changed,
                builder: (context, _) => FutureBuilder<_RegionWeather>(
                  future: _weather[_selected] ??= _load(region),
                  builder: (context, snapshot) {
                    // While another region loads, the snapshot still holds the
                    // previous region's data.
                    final loading =
                        snapshot.connectionState != ConnectionState.done;
                    final weather = loading ? null : snapshot.data;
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
                        SizedBox(height: 12),
                        _WeatherPanel(
                          weather: weather,
                          loading: loading,
                          onRetry: () => setState(() {
                            _weather.remove(_selected);
                          }),
                        ),
                        SizedBox(height: 4),
                        for (final crop in region.crops)
                          _CropRow(
                            crop: crop,
                            next48: weather?.next48,
                            added: isOnFarm(crop.name),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          SizedBox(height: 6),
          _SeasonCard(initialMonth: widget.month ?? DateTime.now().month),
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

/// What is planted and harvested in Cyprus in one month.
class _SeasonCard extends StatefulWidget {
  const _SeasonCard({required this.initialMonth});
  final int initialMonth;

  @override
  State<_SeasonCard> createState() => _SeasonCardState();
}

class _SeasonCardState extends State<_SeasonCard> {
  late var _month = widget.initialMonth;

  void _move(int by) => setState(() {
    _month = (_month - 1 + by) % 12 + 1;
  });

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    // One line per category that has a match.
    List<String> crops(bool Function(CropSeason) test) {
      final lines = <CropCategory, List<String>>{};
      for (final crop in cropCatalogue) {
        if (crop.season case final season? when test(season)) {
          (lines[crop.category] ??= []).add(context.tr(crop.name));
        }
      }
      return [
        for (final MapEntry(:key, :value) in lines.entries)
          '${context.tr(key.label)}: ${value.join(', ')}',
      ];
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconBadge(Icons.calendar_month, color: context.farm.leaf),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.tr('Month by month'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                IconButton(
                  tooltip: context.tr('Previous month'),
                  onPressed: () => _move(-1),
                  icon: Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    DateFormat('LLLL', language).format(DateTime(2000, _month)),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: context.tr('Next month'),
                  onPressed: () => _move(1),
                  icon: Icon(Icons.chevron_right),
                ),
              ],
            ),
            _SeasonList(
              icon: Icons.grass,
              color: context.farm.good,
              title: context.tr('Sowing or planting'),
              crops: crops((s) => s.plantsIn(_month)),
            ),
            SizedBox(height: 12),
            _SeasonList(
              icon: Icons.agriculture,
              color: context.farm.caution,
              title: context.tr('Harvest'),
              crops: crops((s) => s.harvestsIn(_month)),
            ),
            SizedBox(height: 12),
            Text(
              context.tr(
                'Approximate months from published sources; they vary with variety and altitude. Months are shown only for crops with a source for Cyprus.',
              ),
              style: TextStyle(color: context.farm.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _SeasonList extends StatelessWidget {
  const _SeasonList({
    required this.icon,
    required this.color,
    required this.title,
    required this.crops,
  });
  final IconData icon;
  final Color color;
  final String title;

  /// One line of crop names per category.
  final List<String> crops;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20, color: color),
      SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.w600)),
            SizedBox(height: 2),
            if (crops.isEmpty) Text(context.tr('None of the listed crops')),
            for (final line in crops)
              Padding(padding: EdgeInsets.only(bottom: 4), child: Text(line)),
          ],
        ),
      ),
    ],
  );
}

/// "Planting: Nov–Dec · Harvest: May–Jun" for one crop.
class SeasonLine extends StatelessWidget {
  const SeasonLine(this.season, {super.key});
  final CropSeason season;

  @override
  Widget build(BuildContext context) {
    final format = DateFormat(
      'LLL',
      Localizations.localeOf(context).languageCode,
    );
    String months(List<MonthRange> ranges) => [
      for (final (from, to) in ranges)
        [
          for (final month in {from, to}) format.format(DateTime(2000, month)),
        ].join('–'),
    ].join(', ');
    final style = TextStyle(color: context.farm.muted, fontSize: 12);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (season.planting.isNotEmpty)
          Text(
            '${context.tr('Sowing or planting')}: ${months(season.planting)}',
            style: style,
          ),
        if (season.harvest.isNotEmpty)
          Text(
            '${context.tr('Harvest')}: ${months(season.harvest)}',
            style: style,
          ),
      ],
    );
  }
}

typedef _RegionWeather = ({WeatherData now, List<ForecastPeriod> next48});

/// Current weather and the coldest temperature ahead for one region.
class _WeatherPanel extends StatelessWidget {
  const _WeatherPanel({
    required this.weather,
    required this.loading,
    required this.onRetry,
  });
  final _RegionWeather? weather;
  final bool loading;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final weather = this.weather;
    if (loading) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: LinearProgressIndicator(
          semanticsLabel: context.tr('Weather in this region'),
        ),
      );
    }
    if (weather == null) {
      return TextButton.icon(
        onPressed: onRetry,
        icon: Icon(Icons.refresh, size: 18),
        label: Text(context.tr('Region weather unavailable · Retry')),
      );
    }
    final now = weather.now;
    final lowest = weather.next48.map((p) => p.temperature).reduce(math.min);
    final (icon, _) = weatherIcon(now.condition);
    final muted = TextStyle(color: context.farm.muted, fontSize: 12);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.farm.field,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('Weather in this region'), style: muted),
          SizedBox(height: 4),
          Row(
            children: [
              Icon(icon, color: context.farm.caution, size: 30),
              SizedBox(width: 10),
              Text(
                now.temperatureText,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              ),
              SizedBox(width: 10),
              if (now.condition != null) Expanded(child: Text(now.condition!)),
            ],
          ),
          SizedBox(height: 8),
          Text(
            '${context.tr('Humidity')} ${now.humidityText} · ${context.tr('Wind')} ${now.windText}',
          ),
          SizedBox(height: 2),
          Text(
            context.trFill('Lowest in 48 hours: {t} °C', {
              't': lowest.toStringAsFixed(1),
            }),
          ),
          SizedBox(height: 8),
          Text(
            context.tr(
              'Forecast for the marked point, next 48 hours. Frost thresholds are approximate.',
            ),
            style: muted,
          ),
        ],
      ),
    );
  }
}

class _FrostLine extends StatelessWidget {
  const _FrostLine({required this.crop, required this.next48});
  final String crop;
  final List<ForecastPeriod> next48;

  @override
  Widget build(BuildContext context) {
    final (text, color) = switch (frostAdvice(next48, crop).level) {
      AdviceLevel.good => (
        'No frost risk · threshold {th} °C',
        context.farm.good,
      ),
      AdviceLevel.caution => (
        'Near frost threshold · {th} °C',
        context.farm.caution,
      ),
      AdviceLevel.bad => ('Frost risk · threshold {th} °C', context.farm.bad),
    };
    return Row(
      children: [
        Icon(Icons.ac_unit, size: 14, color: color),
        SizedBox(width: 6),
        Expanded(
          child: Text(
            context.trFill(text, {
              'th': frostThresholdFor(crop).toStringAsFixed(0),
            }),
            style: TextStyle(color: context.farm.ink, fontSize: 12),
          ),
        ),
      ],
    );
  }
}

class _CropRow extends StatelessWidget {
  const _CropRow({required this.crop, required this.added, this.next48});
  final RegionCrop crop;

  /// Null until the region's forecast is known.
  final List<ForecastPeriod>? next48;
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
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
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
          if (findCrop(crop.name)?.season case final season?) ...[
            SizedBox(height: 4),
            SeasonLine(season),
          ],
          if (next48 != null) ...[
            SizedBox(height: 4),
            _FrostLine(crop: crop.name, next48: next48!),
          ],
        ],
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
