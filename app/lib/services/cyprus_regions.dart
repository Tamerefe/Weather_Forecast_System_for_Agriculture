/// Farming regions of Cyprus and crops commonly grown there.
///
/// This is general, published background knowledge to help growers explore
/// options. It is not a soil or water survey: local conditions decide what
/// grows well on a given plot.
library;

enum WaterNeed { low, medium, high }

class RegionCrop {
  const RegionCrop(this.name, this.water);

  /// English crop name; also the translation key and the name saved when the
  /// grower adds it to their farm.
  final String name;
  final WaterNeed water;
}

class CyprusRegion {
  const CyprusRegion({
    required this.name,
    required this.summary,
    required this.lat,
    required this.lon,
    required this.crops,
  });

  /// Translation key of the region's name.
  final String name;

  /// Translation key of a one-sentence description.
  final String summary;
  final double lat, lon;
  final List<RegionCrop> crops;
}

const cyprusRegions = [
  CyprusRegion(
    name: 'Morphou plain',
    summary: 'The island\'s main citrus area. Irrigated orchards; groundwater salinity is a concern.',
    lat: 35.19,
    lon: 32.99,
    crops: [
      RegionCrop('Orange', WaterNeed.high),
      RegionCrop('Mandarin', WaterNeed.high),
      RegionCrop('Lemon', WaterNeed.high),
      RegionCrop('Grapefruit', WaterNeed.high),
    ],
  ),
  CyprusRegion(
    name: 'Mesaoria plain',
    summary: 'Wide, dry central plain. Mostly rain-fed cereals sown in autumn and harvested in spring.',
    lat: 35.16,
    lon: 33.55,
    crops: [
      RegionCrop('Barley', WaterNeed.low),
      RegionCrop('Wheat', WaterNeed.low),
    ],
  ),
  CyprusRegion(
    name: 'Kyrenia coast',
    summary: 'Narrow coastal strip north of the Kyrenia mountains, milder and more humid than the plain.',
    lat: 35.31,
    lon: 33.30,
    crops: [
      RegionCrop('Olive', WaterNeed.low),
      RegionCrop('Carob', WaterNeed.low),
      RegionCrop('Lemon', WaterNeed.high),
    ],
  ),
  CyprusRegion(
    name: 'Karpas peninsula',
    summary: 'Traditional dry farming with little irrigation; olive and carob groves among fields.',
    lat: 35.51,
    lon: 34.22,
    crops: [
      RegionCrop('Olive', WaterNeed.low),
      RegionCrop('Carob', WaterNeed.low),
      RegionCrop('Barley', WaterNeed.low),
    ],
  ),
  CyprusRegion(
    name: 'Red soil villages',
    summary: 'Red soils in the south-east, known for spring and autumn potatoes grown with irrigation.',
    lat: 35.04,
    lon: 33.90,
    crops: [
      RegionCrop('Potato', WaterNeed.medium),
      RegionCrop('Tomato', WaterNeed.medium),
      RegionCrop('Watermelon', WaterNeed.medium),
    ],
  ),
  CyprusRegion(
    name: 'Troodos mountains',
    summary: 'Cool slopes with vineyards and orchards; frost is more likely here than on the coast.',
    lat: 34.95,
    lon: 32.88,
    crops: [
      RegionCrop('Grape', WaterNeed.low),
      RegionCrop('Apple', WaterNeed.medium),
      RegionCrop('Cherry', WaterNeed.medium),
      RegionCrop('Pear', WaterNeed.medium),
      RegionCrop('Hazelnut', WaterNeed.medium),
    ],
  ),
  CyprusRegion(
    name: 'Paphos coast',
    summary: 'The mildest winters on the island, suited to subtropical fruit with irrigation.',
    lat: 34.82,
    lon: 32.47,
    crops: [
      RegionCrop('Banana', WaterNeed.high),
      RegionCrop('Avocado', WaterNeed.high),
    ],
  ),
];

/// Simplified coastline of Cyprus as (longitude, latitude), clockwise from
/// the Akamas peninsula. Schematic only: about 1–3 km accuracy.
const cyprusOutline = <(double, double)>[
  (32.28, 35.10),
  (32.31, 34.97),
  (32.34, 34.87),
  (32.41, 34.76),
  (32.50, 34.70),
  (32.62, 34.67),
  (32.76, 34.65),
  (32.88, 34.66),
  (32.94, 34.59),
  (33.02, 34.56),
  (33.06, 34.62),
  (33.06, 34.67),
  (33.16, 34.70),
  (33.30, 34.72),
  (33.45, 34.75),
  (33.59, 34.81),
  (33.64, 34.91),
  (33.73, 34.96),
  (33.85, 34.97),
  (33.98, 34.97),
  (34.08, 34.96),
  (34.06, 35.03),
  (33.99, 35.07),
  (33.95, 35.13),
  (33.93, 35.21),
  (33.95, 35.30),
  (34.10, 35.38),
  (34.26, 35.46),
  (34.41, 35.55),
  (34.52, 35.63),
  (34.59, 35.69),
  (34.51, 35.68),
  (34.37, 35.62),
  (34.20, 35.55),
  (34.04, 35.48),
  (33.90, 35.42),
  (33.70, 35.38),
  (33.52, 35.36),
  (33.32, 35.34),
  (33.15, 35.36),
  (33.00, 35.38),
  (32.92, 35.40),
  (32.90, 35.30),
  (32.86, 35.18),
  (32.80, 35.14),
  (32.68, 35.18),
  (32.55, 35.15),
  (32.45, 35.06),
  (32.36, 35.06),
];

/// Bounds of the map, in degrees.
const cyprusWest = 32.15, cyprusEast = 34.72;
const cyprusSouth = 34.48, cyprusNorth = 35.78;
