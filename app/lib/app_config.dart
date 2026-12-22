const supportedCities = [
  "Izmir",
  "Istanbul",
  "Ankara",
  "Antalya",
  "Adana",
  "Bursa",
  "Konya",
  "Gaziantep",
  "Kayseri",
  "Mersin",
  "Samsun",
  "Trabzon",
  "Hatay",
  ...cyprusCities,
];

const cyprusCities = [
  "Nicosia",
  "Kyrenia",
  "Famagusta",
  "Morphou",
  "Iskele",
  "Lefke",
  "Limassol",
  "Larnaca",
  "Paphos",
];

/// Cyprus cities are requested by (latitude, longitude): some of their names
/// also belong to places in other countries.
const cityCoordinates = {
  "Nicosia": (35.18, 33.36),
  "Kyrenia": (35.34, 33.32),
  "Famagusta": (35.12, 33.94),
  "Morphou": (35.20, 32.99),
  "Iskele": (35.29, 33.89),
  "Lefke": (35.11, 32.85),
  "Limassol": (34.68, 33.04),
  "Larnaca": (34.92, 33.63),
  "Paphos": (34.78, 32.42),
};
