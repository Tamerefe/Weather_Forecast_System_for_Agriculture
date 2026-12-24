/// Approximate planting and harvest months in Cyprus.
///
/// Compiled from the published sources listed in the README. Months vary with
/// the variety, altitude and year. Months are given only where a source for
/// Cyprus was found, so many crops have no planting months.
library;

/// An inclusive range of months (1-12) that may run past December.
typedef MonthRange = (int, int);

class CropSeason {
  const CropSeason({this.planting = const [], this.harvest = const []});
  final List<MonthRange> planting, harvest;

  bool plantsIn(int month) => planting.any((r) => _contains(r, month));
  bool harvestsIn(int month) => harvest.any((r) => _contains(r, month));

  static bool _contains(MonthRange range, int month) {
    final (from, to) = range;
    return from <= to
        ? month >= from && month <= to
        : month >= from || month <= to;
  }
}
