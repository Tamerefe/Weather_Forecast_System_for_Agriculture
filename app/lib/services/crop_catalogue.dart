/// Crops grown in Cyprus, by category, with everything the app knows about
/// each of them. The sources are listed in the README.
///
/// Values without a source are left out: such a crop gets no water budget or
/// no months instead of a guess.
library;

import 'crop_seasons.dart';

enum CropCategory {
  citrus('Citrus'),
  nuts('Olive, carob and nuts'),
  orchard('Orchard fruit'),
  subtropical('Grapes, berries and subtropical fruit'),
  summer('Summer vegetables'),
  winter('Winter and leafy vegetables'),
  roots('Root and bulb crops'),
  legumes('Legumes'),
  field('Cereals, forage and field crops'),
  herbs('Herbs and aromatic plants');

  const CropCategory(this.label);

  /// Translation key of the category's name.
  final String label;
}

class Crop {
  const Crop(
    this.name,
    this.turkish,
    this.category, {
    required this.frost,
    this.kc,
    this.resting,
    this.planting = const [],
    this.harvest = const [],
    this.aliases = const [],
  });

  /// English name; also the name saved on the farm.
  final String name;
  final String turkish;
  final CropCategory category;

  /// Approximate temperature (°C) below which frost damage becomes likely.
  final double frost;

  /// Mid-season crop coefficient from FAO-56, Table 12 (no ground cover; 70%
  /// canopy for citrus, wine grapes, established bananas). Null when the crop
  /// is not in the table.
  final double? kc;

  /// Months without leaves or without a crop in the field.
  final MonthRange? resting;

  /// Months in Cyprus, empty where no source was found.
  final List<MonthRange> planting, harvest;

  /// Other names a grower may type.
  final List<String> aliases;

  CropSeason? get season => planting.isEmpty && harvest.isEmpty
      ? null
      : CropSeason(planting: planting, harvest: harvest);
}

const _citrus = CropCategory.citrus, _nuts = CropCategory.nuts;
const _orchard = CropCategory.orchard, _warm = CropCategory.subtropical;
const _summer = CropCategory.summer, _winter = CropCategory.winter;
const _roots = CropCategory.roots, _legumes = CropCategory.legumes;
const _field = CropCategory.field, _herbs = CropCategory.herbs;

/// Leafless months of deciduous orchards and vines.
const _leafless = (11, 3);

const cropCatalogue = <Crop>[
  // Citrus
  Crop('Orange', 'Portakal', _citrus, frost: -2, kc: 0.65, harvest: [(11, 5)]),
  Crop(
    'Mandarin',
    'Mandalina',
    _citrus,
    frost: -1,
    kc: 0.65,
    harvest: [(11, 2)],
  ),
  Crop('Lemon', 'Limon', _citrus, frost: 0, kc: 0.65, harvest: [(10, 6)]),
  Crop(
    'Grapefruit',
    'Greyfurt',
    _citrus,
    frost: -2,
    kc: 0.65,
    harvest: [(12, 4)],
  ),
  Crop(
    'Lime',
    'Misket limonu',
    _citrus,
    frost: 0,
    kc: 0.65,
    harvest: [(10, 3)],
  ),
  Crop('Pomelo', 'Pomelo', _citrus, frost: -2, kc: 0.65, harvest: [(10, 3)]),

  // Olive, carob and nuts
  Crop('Olive', 'Zeytin', _nuts, frost: -3, kc: 0.70, harvest: [(10, 12)]),
  Crop(
    'Carob',
    'Keçiboynuzu',
    _nuts,
    frost: -4,
    harvest: [(8, 9)],
    aliases: ['harnup'],
  ),
  Crop(
    'Almond',
    'Badem',
    _nuts,
    frost: -2,
    kc: 0.90,
    resting: (11, 2),
    harvest: [(7, 8)],
  ),
  Crop(
    'Walnut',
    'Ceviz',
    _nuts,
    frost: -1,
    kc: 1.10,
    resting: _leafless,
    harvest: [(9, 11)],
  ),
  Crop('Hazelnut', 'Fındık', _nuts, frost: -2, harvest: [(8, 8)]),
  Crop(
    'Pistachio',
    'Antep fıstığı',
    _nuts,
    frost: -2,
    kc: 1.10,
    resting: _leafless,
  ),
  Crop('Chestnut', 'Kestane', _nuts, frost: -2),

  // Orchard fruit
  Crop(
    'Apple',
    'Elma',
    _orchard,
    frost: -2,
    kc: 0.95,
    resting: _leafless,
    harvest: [(9, 11)],
  ),
  Crop(
    'Pear',
    'Armut',
    _orchard,
    frost: -2,
    kc: 0.95,
    resting: _leafless,
    harvest: [(9, 11)],
  ),
  Crop('Quince', 'Ayva', _orchard, frost: -2, harvest: [(9, 10)]),
  Crop(
    'Cherry',
    'Kiraz',
    _orchard,
    frost: -2,
    kc: 0.95,
    resting: _leafless,
    harvest: [(5, 6)],
  ),
  Crop(
    'Peach',
    'Şeftali',
    _orchard,
    frost: -2,
    kc: 0.90,
    resting: _leafless,
    harvest: [(6, 7)],
  ),
  Crop(
    'Nectarine',
    'Nektarin',
    _orchard,
    frost: -2,
    kc: 0.90,
    resting: _leafless,
    harvest: [(6, 7)],
  ),
  Crop(
    'Apricot',
    'Kayısı',
    _orchard,
    frost: -2,
    kc: 0.90,
    resting: _leafless,
    harvest: [(5, 6)],
  ),
  Crop(
    'Plum',
    'Erik',
    _orchard,
    frost: -2,
    kc: 0.90,
    resting: _leafless,
    harvest: [(5, 7)],
  ),
  Crop('Fig', 'İncir', _orchard, frost: -1, harvest: [(7, 10)]),
  Crop('Pomegranate', 'Nar', _orchard, frost: -2, harvest: [(9, 11)]),
  Crop(
    'Loquat',
    'Yenidünya',
    _orchard,
    frost: -2,
    harvest: [(3, 5)],
    aliases: ['malta eriği'],
  ),
  Crop(
    'Persimmon',
    'Trabzon hurması',
    _orchard,
    frost: -2,
    harvest: [(10, 1)],
    aliases: ['cennet hurması'],
  ),

  // Grapes, berries and subtropical fruit
  Crop(
    'Grape',
    'Üzüm',
    _warm,
    frost: -2,
    kc: 0.70,
    resting: _leafless,
    harvest: [(8, 10)],
  ),
  Crop('Strawberry', 'Çilek', _warm, frost: 0, kc: 0.85, harvest: [(2, 5)]),
  Crop('Banana', 'Muz', _warm, frost: 2, kc: 1.20, harvest: [(10, 4)]),
  Crop('Avocado', 'Avokado', _warm, frost: -1, kc: 0.85, harvest: [(9, 4)]),
  Crop('Mango', 'Mango', _warm, frost: 0),
  Crop('Papaya', 'Papaya', _warm, frost: 0),
  Crop('Dragon fruit', 'Ejder meyvesi', _warm, frost: 0, aliases: ['pitaya']),
  Crop('Kiwi', 'Kivi', _warm, frost: -1, kc: 1.05, resting: _leafless),
  Crop('Date palm', 'Hurma', _warm, frost: -4, kc: 0.95),
  Crop(
    'Prickly pear',
    'Frenk inciri',
    _warm,
    frost: -3,
    harvest: [(8, 9)],
    aliases: ['babutsa', 'dikenli incir'],
  ),

  // Summer vegetables
  Crop(
    'Tomato',
    'Domates',
    _summer,
    frost: 2,
    kc: 1.15,
    planting: [(2, 8)],
    harvest: [(6, 12)],
  ),
  Crop(
    'Cucumber',
    'Salatalık',
    _summer,
    frost: 0,
    kc: 1.00,
    harvest: [(4, 7)],
    aliases: ['hıyar'],
  ),
  Crop('Pepper', 'Biber', _summer, frost: 0, kc: 1.05, harvest: [(6, 9)]),
  Crop(
    'Aubergine',
    'Patlıcan',
    _summer,
    frost: 0,
    kc: 1.05,
    harvest: [(6, 9)],
    aliases: ['eggplant'],
  ),
  Crop(
    'Courgette',
    'Kabak',
    _summer,
    frost: 0,
    kc: 0.95,
    harvest: [(4, 6)],
    aliases: ['zucchini', 'sakız kabağı'],
  ),
  Crop('Pumpkin', 'Balkabağı', _summer, frost: 0, kc: 1.00, harvest: [(9, 10)]),
  Crop('Okra', 'Bamya', _summer, frost: 1, harvest: [(7, 8)]),
  Crop(
    'Green bean',
    'Taze fasulye',
    _summer,
    frost: 0,
    kc: 1.05,
    harvest: [(5, 6)],
  ),
  Crop(
    'Sweet corn',
    'Tatlı mısır',
    _summer,
    frost: -1,
    kc: 1.15,
    harvest: [(8, 8)],
    aliases: ['corn', 'maize', 'mısır'],
  ),
  Crop('Watermelon', 'Karpuz', _summer, frost: 0, kc: 1.00, harvest: [(5, 8)]),
  Crop('Melon', 'Kavun', _summer, frost: 0, kc: 1.05, harvest: [(6, 8)]),
  Crop(
    'Jute mallow',
    'Molehiya',
    _summer,
    frost: 1,
    aliases: ['molokhia', 'mulukhiyah', 'molohiya'],
  ),

  // Winter and leafy vegetables
  Crop(
    'Cabbage',
    'Lahana',
    _winter,
    frost: -4,
    kc: 1.05,
    planting: [(9, 10)],
    harvest: [(10, 2)],
  ),
  Crop(
    'Cauliflower',
    'Karnabahar',
    _winter,
    frost: -2,
    kc: 1.05,
    planting: [(9, 10)],
    harvest: [(11, 1)],
  ),
  Crop(
    'Broccoli',
    'Brokoli',
    _winter,
    frost: -2,
    kc: 1.05,
    planting: [(9, 10)],
    harvest: [(10, 1)],
  ),
  Crop(
    'Lettuce',
    'Marul',
    _winter,
    frost: -1,
    kc: 1.00,
    planting: [(9, 11)],
    harvest: [(10, 3)],
  ),
  Crop(
    'Spinach',
    'Ispanak',
    _winter,
    frost: -4,
    kc: 1.00,
    planting: [(10, 10)],
    harvest: [(11, 3)],
  ),
  Crop(
    'Swiss chard',
    'Pazı',
    _winter,
    frost: -3,
    planting: [(9, 10)],
    harvest: [(10, 3)],
  ),
  Crop(
    'Rocket',
    'Roka',
    _winter,
    frost: -3,
    planting: [(9, 11)],
    harvest: [(10, 3)],
    aliases: ['arugula'],
  ),
  Crop('Celery', 'Kereviz', _winter, frost: -1, kc: 1.05),
  Crop('Leek', 'Pırasa', _winter, frost: -5, harvest: [(11, 1)]),
  Crop('Artichoke', 'Enginar', _winter, frost: -1, kc: 1.00, harvest: [(1, 4)]),

  // Root and bulb crops
  Crop(
    'Potato',
    'Patates',
    _roots,
    frost: -1,
    kc: 1.15,
    planting: [(8, 10), (11, 2)],
    harvest: [(4, 6), (11, 12)],
  ),
  Crop(
    'Taro',
    'Kolokas',
    _roots,
    frost: 0,
    harvest: [(9, 5)],
    aliases: ['colocasia', 'kolokasi', 'gölevez'],
  ),
  Crop(
    'Sweet potato',
    'Tatlı patates',
    _roots,
    frost: 0,
    kc: 1.15,
    harvest: [(9, 10)],
  ),
  Crop(
    'Carrot',
    'Havuç',
    _roots,
    frost: -3,
    kc: 1.05,
    planting: [(10, 11)],
    harvest: [(9, 10), (12, 2)],
  ),
  Crop(
    'Beetroot',
    'Pancar',
    _roots,
    frost: -3,
    kc: 1.05,
    planting: [(10, 11)],
    harvest: [(12, 2)],
  ),
  Crop('Radish', 'Turp', _roots, frost: -2, kc: 0.90, planting: [(9, 11)]),
  Crop('Turnip', 'Şalgam', _roots, frost: -3, kc: 1.10, planting: [(10, 11)]),
  Crop(
    'Onion',
    'Soğan',
    _roots,
    frost: -3,
    kc: 1.05,
    planting: [(11, 11)],
    harvest: [(5, 6)],
  ),
  Crop(
    'Garlic',
    'Sarımsak',
    _roots,
    frost: -4,
    kc: 1.00,
    planting: [(11, 11)],
    harvest: [(5, 6)],
  ),

  // Legumes
  Crop(
    'Broad bean',
    'Bakla',
    _legumes,
    frost: -2,
    kc: 1.15,
    planting: [(11, 11)],
    harvest: [(2, 5)],
    aliases: ['fava bean'],
  ),
  Crop(
    'Pea',
    'Bezelye',
    _legumes,
    frost: -2,
    kc: 1.15,
    planting: [(11, 11)],
    harvest: [(2, 4)],
  ),
  Crop('Chickpea', 'Nohut', _legumes, frost: -2, kc: 1.00),
  Crop('Lentil', 'Mercimek', _legumes, frost: -2, kc: 1.10),
  Crop(
    'Black-eyed pea',
    'Börülce',
    _legumes,
    frost: 0,
    kc: 1.05,
    aliases: ['cowpea', 'lolla'],
  ),
  Crop(
    'Dry bean',
    'Kuru fasulye',
    _legumes,
    frost: 0,
    kc: 1.15,
    aliases: ['fasulye'],
  ),

  // Cereals, forage and field crops
  Crop(
    'Barley',
    'Arpa',
    _field,
    frost: -8,
    kc: 1.15,
    resting: (6, 10),
    planting: [(11, 12)],
    harvest: [(4, 5)],
  ),
  Crop(
    'Wheat',
    'Buğday',
    _field,
    frost: -8,
    kc: 1.15,
    resting: (7, 10),
    planting: [(11, 12)],
    harvest: [(5, 6)],
  ),
  Crop('Oats', 'Yulaf', _field, frost: -6, kc: 1.15, resting: (7, 10)),
  Crop('Vetch', 'Fiğ', _field, frost: -3),
  Crop('Alfalfa', 'Yonca', _field, frost: -4, kc: 0.95, aliases: ['lucerne']),
  Crop(
    'Groundnut',
    'Yer fıstığı',
    _field,
    frost: 0,
    kc: 1.15,
    aliases: ['peanut'],
  ),
  Crop('Sesame', 'Susam', _field, frost: 0, kc: 1.10),
  Crop('Tobacco', 'Tütün', _field, frost: 0),

  // Herbs and aromatic plants
  Crop('Parsley', 'Maydanoz', _herbs, frost: -3),
  Crop(
    'Coriander',
    'Kişniş',
    _herbs,
    frost: -2,
    aliases: ['cilantro', 'golyandro'],
  ),
  Crop('Dill', 'Dereotu', _herbs, frost: -2),
  Crop('Mint', 'Nane', _herbs, frost: -3, kc: 1.15),
  Crop('Basil', 'Fesleğen', _herbs, frost: 2, aliases: ['reyhan']),
  Crop('Oregano', 'Kekik', _herbs, frost: -5),
  Crop('Sage', 'Adaçayı', _herbs, frost: -5),
  Crop('Rosemary', 'Biberiye', _herbs, frost: -5),
  Crop('Lavender', 'Lavanta', _herbs, frost: -5),
  Crop('Caper', 'Kapari', _herbs, frost: -3, aliases: ['gabbar']),
  Crop('Damask rose', 'Yağ gülü', _herbs, frost: -2),
];

/// Lower case for both languages: "İncir", "incir" and "INCIR" are the same.
String foldName(String name) =>
    name.trim().replaceAll('İ', 'i').toLowerCase().replaceAll('ı', 'i');

final _byName = {
  for (final crop in cropCatalogue)
    for (final name in [crop.name, crop.turkish, ...crop.aliases])
      foldName(name): crop,
};

/// The catalogue entry for a name in either language, or null.
Crop? findCrop(String? name) => name == null ? null : _byName[foldName(name)];
