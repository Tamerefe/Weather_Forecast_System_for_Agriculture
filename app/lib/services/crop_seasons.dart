/// Approximate planting and harvest months in Cyprus.
///
/// Compiled from the published sources listed in the README. Months vary with
/// the variety, altitude and year. Planting months are given only where a
/// source for Cyprus was found, so tree crops and vines have none.
library;

/// An inclusive range of months (1-12) that may run past December.
typedef MonthRange = (int, int);

class CropSeason {
  const CropSeason({this.planting = const [], required this.harvest});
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

const cropSeasons = {
  'Orange': CropSeason(harvest: [(11, 5)]),
  'Mandarin': CropSeason(harvest: [(11, 2)]),
  'Lemon': CropSeason(harvest: [(10, 6)]),
  'Grapefruit': CropSeason(harvest: [(12, 4)]),
  'Barley': CropSeason(planting: [(11, 12)], harvest: [(4, 5)]),
  'Wheat': CropSeason(planting: [(11, 12)], harvest: [(5, 6)]),
  'Olive': CropSeason(harvest: [(10, 12)]),
  'Carob': CropSeason(harvest: [(8, 9)]),
  // Two crops a year.
  'Potato': CropSeason(
    planting: [(8, 10), (11, 2)],
    harvest: [(4, 6), (11, 12)],
  ),
  'Tomato': CropSeason(planting: [(2, 8)], harvest: [(6, 12)]),
  'Grape': CropSeason(harvest: [(8, 10)]),
  'Apple': CropSeason(harvest: [(9, 11)]),
  'Cherry': CropSeason(harvest: [(5, 6)]),
  'Banana': CropSeason(harvest: [(10, 4)]),
  'Avocado': CropSeason(harvest: [(9, 4)]),
};
