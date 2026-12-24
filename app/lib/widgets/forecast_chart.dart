import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../services/weather_service.dart';
import '../theme.dart';

/// Scrollable chart of the 3-hourly forecast: a temperature line above
/// bars for the chance of precipitation.
class ForecastChart extends StatelessWidget {
  const ForecastChart({super.key, required this.periods});
  final List<ForecastPeriod> periods;

  static const slot = 48.0;
  static const height = 190.0;

  @override
  Widget build(BuildContext context) {
    final farm = context.farm;
    final temps = periods.map((p) => p.temperature);
    final rainy = periods.where((p) => (p.rainChance ?? 0) > 0).length;
    return Semantics(
      label: context.trFill(
        'Temperature chart: {min} to {max} °C, precipitation possible in {n} periods',
        {
          'min': temps.reduce(math.min).toStringAsFixed(0),
          'max': temps.reduce(math.max).toStringAsFixed(0),
          'n': '$rainy',
        },
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        // Lays out over a hundred labels, so keep it out of scrolling repaints.
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size(periods.length * slot, height),
            painter: _ChartPainter(
              periods: periods,
              font: Theme.of(context).textTheme.labelSmall!,
              weekday: (day) =>
                  MaterialLocalizations.of(context).formatShortMonthDay(day),
              line: farm.caution,
              frost: farm.water,
              rain: farm.water,
              text: farm.ink,
              muted: farm.muted,
              grid: farm.line,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.periods,
    required this.font,
    required this.weekday,
    required this.line,
    required this.frost,
    required this.rain,
    required this.text,
    required this.muted,
    required this.grid,
  });

  final List<ForecastPeriod> periods;

  /// Theme text style the labels are derived from.
  final TextStyle font;
  final String Function(DateTime day) weekday;
  final Color line, frost, rain, text, muted, grid;

  static const _dayTop = 0.0;
  static const _lineTop = 44.0, _lineBottom = 104.0;
  static const _barTop = 118.0, _barBottom = 160.0;
  static const _hourTop = 168.0;

  void _label(
    Canvas canvas,
    String value,
    Offset center,
    Color color, {
    double size = 11,
    FontWeight weight = FontWeight.w500,
    bool left = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: font.copyWith(
          color: color,
          fontSize: size,
          fontWeight: weight,
          letterSpacing: 0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      left
          ? Offset(center.dx, center.dy)
          : center - Offset(painter.width / 2, 0),
    );
    painter.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (periods.isEmpty) return;
    const slot = ForecastChart.slot;
    final temps = periods.map((p) => p.temperature).toList();
    final low = temps.reduce(math.min), high = temps.reduce(math.max);
    final span = math.max(high - low, 1.0);
    double x(int i) => slot * i + slot / 2;
    double y(double t) =>
        _lineBottom - (t - low) / span * (_lineBottom - _lineTop);

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;

    // Day boundaries and labels.
    for (var i = 0; i < periods.length; i++) {
      final t = periods[i].cityTime;
      if (i == 0 || t.day != periods[i - 1].cityTime.day) {
        if (i > 0) {
          canvas.drawLine(
            Offset(slot * i, _dayTop),
            Offset(slot * i, size.height),
            gridPaint,
          );
        }
        _label(
          canvas,
          weekday(DateTime.utc(t.year, t.month, t.day)),
          Offset(slot * i + 6, _dayTop),
          text,
          size: 12,
          weight: FontWeight.w700,
          left: true,
        );
      }
    }

    // Freezing line when the range crosses 0 °C.
    if (low < 0 && high > 0) {
      final zero = y(0);
      final dash = Paint()
        ..color = frost.withValues(alpha: 0.6)
        ..strokeWidth = 1;
      for (var d = 0.0; d < size.width; d += 8) {
        canvas.drawLine(Offset(d, zero), Offset(d + 4, zero), dash);
      }
    }

    // Precipitation bars.
    for (var i = 0; i < periods.length; i++) {
      final chance = periods[i].rainChance ?? 0;
      final h = (_barBottom - _barTop) * chance / 100;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(x(i) - 10, _barBottom - h, x(i) + 10, _barBottom),
          const Radius.circular(4),
        ),
        Paint()..color = rain.withValues(alpha: 0.25 + 0.6 * chance / 100),
      );
      if (chance >= 10) {
        _label(canvas, '$chance%', Offset(x(i), _barBottom - h - 14), rain);
      }
      final hour = periods[i].cityTime.hour.toString().padLeft(2, '0');
      _label(canvas, hour, Offset(x(i), _hourTop), muted);
    }

    // Temperature area and line.
    final path = Path()..moveTo(x(0), y(temps[0]));
    for (var i = 1; i < temps.length; i++) {
      final cx = (x(i - 1) + x(i)) / 2;
      path.cubicTo(cx, y(temps[i - 1]), cx, y(temps[i]), x(i), y(temps[i]));
    }
    final area = Path.from(path)
      ..lineTo(x(temps.length - 1), _lineBottom + 6)
      ..lineTo(x(0), _lineBottom + 6)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [line.withValues(alpha: 0.28), line.withValues(alpha: 0)],
        ).createShader(Rect.fromLTRB(0, _lineTop, size.width, _lineBottom)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i < temps.length; i++) {
      final color = temps[i] < 0 ? frost : line;
      canvas.drawCircle(Offset(x(i), y(temps[i])), 3.5, Paint()..color = color);
      _label(
        canvas,
        '${temps[i].round()}°',
        Offset(x(i), y(temps[i]) - 20),
        temps[i] < 0 ? frost : text,
        size: 12,
        weight: FontWeight.w700,
      );
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.periods != periods || old.text != text || old.line != line;
}
