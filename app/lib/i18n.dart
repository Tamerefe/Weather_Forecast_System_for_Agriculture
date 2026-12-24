import 'package:flutter/widgets.dart';

import 'services/app_storage.dart';
import 'services/crop_catalogue.dart';

extension AppTranslations on BuildContext {
  String tr(String text) =>
      translate(Localizations.localeOf(this).languageCode, text);

  /// Translates [text] and fills its `{name}` placeholders.
  String trFill(String text, Map<String, String> values) =>
      fill(tr(text), values);

  /// Display name of a place: see [placeLabel].
  String placeName(String place) =>
      placeLabel(Localizations.localeOf(this).languageCode, place);
}

/// Display name of a place: a city, the garden saved at a `geo:` place, or
/// "My location".
String placeLabel(String languageCode, String place) {
  if (!place.startsWith('geo:')) return translate(languageCode, place);
  final active = AppStorage.activeCropName;
  final here = [
    for (final crop in AppStorage.farmCrops)
      if (crop['place'] == place) crop['name'] as String,
  ];
  if (here.isEmpty) return translate(languageCode, 'My location');
  return fill(translate(languageCode, '{crop} garden'), {
    'crop': translate(languageCode, here.contains(active) ? active! : here[0]),
  });
}

/// Translation without a BuildContext (e.g. in a background task).
String translate(String languageCode, String text) =>
    languageCode == 'tr' ? (_turkish[text] ?? _cropNames[text] ?? text) : text;

String fill(String text, Map<String, String> values) => values.entries.fold(
  text,
  (result, e) => result.replaceAll('{${e.key}}', e.value),
);

/// Crop names come from the catalogue.
final _cropNames = {for (final c in cropCatalogue) c.name: c.turkish};

const _turkish = {
  '2 weeks': '2 hafta',
  'Week': 'Hafta',
  'Month': 'Ay',
  'Planned irrigation reduction': 'Planlanan sulama azaltımı',
  'Below-freezing forecast': 'Sıfırın altında sıcaklık tahmini',

  "Dashboard": "Ana sayfa",
  "Crop": "Ürün",
  "Weather": "Hava",
  "Profile": "Profil",
  "Language": "Dil",
  "Theme": "Tema",
  "System": "Sistem",
  "Light": "Açık",
  "Dark": "Koyu",
  "Good Morning!": "Günaydın!",
  "Good Afternoon!": "İyi günler!",
  "Good Evening!": "İyi akşamlar!",
  "Good Night!": "İyi geceler!",
  "Farm notes": "Tarla notları",
  "Calendar reminders": "Takvim hatırlatmaları",
  "Temperature chart: {min} to {max} °C, precipitation possible in {n} periods":
      "Sıcaklık grafiği: {min} ile {max} °C arası, {n} dönemde yağış ihtimali",
  "Starts at {time} · {category}": "{time} başlıyor · {category}",
  "A notification one hour before each farm event":
      "Her tarla etkinliğinden bir saat önce bildirim",
  "Current weather": "Güncel hava",
  "Humidity": "Nem",
  "Wind": "Rüzgâr",
  "Observed": "Ölçüm zamanı",
  "Refresh Weather": "Havayı yenile",
  "API key is not configured": "Hava servisi yapılandırılmadı",
  "Could not reach weather service": "Hava servisine ulaşılamadı",
  "Incomplete weather observation": "Ölçüm verileri eksik",
  "Unexpected weather data": "Hava verisi okunamadı",
  "5-day forecast": "5 günlük tahmin",
  "Refresh forecast": "Tahmini yenile",
  "Forecast unavailable · Retry": "Tahmin alınamadı · Tekrar dene",
  "Chance of precipitation": "Yağış olasılığı",
  "Harvest & Farm Calendar": "Hasat ve tarla takvimi",
  "Add Event": "Etkinlik ekle",
  "Add Farm Event": "Tarla etkinliği ekle",
  "Event Title": "Etkinlik adı",
  "Enter event title": "Etkinlik adını girin",
  "Category": "Kategori",
  "Harvest": "Hasat",
  "Planting": "Ekim",
  "Pruning": "Budama",
  "Irrigation": "Sulama",
  "Frost check": "Don kontrolü",
  "Fertilizing": "Gübreleme",
  "Pest Control": "Zararlı mücadelesi",
  "Other": "Diğer",
  "Time": "Saat",
  "Notes": "Notlar",
  "Add additional details": "Ayrıntı ekleyin",
  "Cancel": "İptal",
  "Save": "Kaydet",
  "Please enter an event title": "Etkinlik adını girin",
  "Add New Crop": "Yeni ürün ekle",
  "Please enter a crop name": "Ürün adını girin",
  "Please enter a valid area": "Geçerli bir alan girin",
  "Crop Name": "Ürün adı",
  "Hectares": "Hektar",
  "hectares": "hektar",
  "Donums": "Dönüm",
  "donums": "dönüm",
  "Area unit": "Alan birimi",
  "Donum, Cyprus (1,338 m²)": "Dönüm, Kıbrıs (1.338 m²)",
  "Donum, Türkiye (1,000 m²)": "Dönüm, Türkiye (1.000 m²)",
  "Crop added": "Ürün eklendi",
  "Crop area updated": "Ürünün alanı güncellendi",
  "Calendar entries": "Takvim kayıtları",
  "Add": "Ekle",
  "Farm calendar": "Tarla takvimi",
  "Plan work on this device. Android phones get a reminder one hour before, unless reminders are off in Profile. Entries do not control equipment.": "İşlerinizi bu cihazda planlayın. Profil'de hatırlatmalar açıksa Android telefonunuza bir saat önce bildirim gelir. Kayıtlar ekipmanı çalıştırmaz.",
  "Delete": "Sil",
  "Delete crop": "Ürünü sil",
  "Delete {crop}? Its area and garden location are removed. Calendar entries stay.": "{crop} silinsin mi? Alanı ve bahçe konumu da silinir. Takvim kayıtları kalır.",
  "Delete note": "Notu sil",
  "Delete this note?": "Bu not silinsin mi?",
  "No specific crop": "Belirli bir ürün yok",
  "Saved to your farm calendar": "Tarla takvimine kaydedildi",
  "Explore other crops": "Diğer ürünler",
  "Alternative crop": "Alternatif ürün",
  "Plan": "Planla",
  "Edit profile": "Profili düzenle",
  "Name": "Ad",
  "Local farm profile": "Yerel çiftlik profili",
  "Crops": "Ürünler",
  "Planted area": "Ekili alan",
  "Farm": "Çiftlik",
  "Settings": "Ayarlar",
  "Help & Support": "Yardım ve destek",
  "In-app reminders are turned off.": "Uygulama içi hatırlatmalar kapalı.",
  "No upcoming farm events.": "Yaklaşan tarla etkinliği yok.",
  "Private notes saved on this device": "Bu cihaza kaydedilen kişisel notlar",
  "Farm note": "Tarla notu",
  "Save note": "Notu kaydet",
  // Location
  "My location": "Konumum",
  "Use my location": "Konumumu kullan",
  "Location services are turned off": "Konum servisleri kapalı",
  "Location permission was denied": "Konum izni verilmedi",
  "Could not get your location": "Konumunuz alınamadı",
  // Offline
  "Offline · last updated {time}": "Çevrimdışı · son güncelleme {time}",
  // Advice
  "Is today suitable?": "Bugün uygun mu?",
  "For {crop} · frost threshold {th} °C (approx.)":
      "{crop} için · don eşiği {th} °C (yaklaşık)",
  "Advice needs the forecast · Retry":
      "Tavsiye için tahmin gerekli · Tekrar dene",
  "Rule-based guidance from the forecast. Check local conditions before acting.": "Tahmine dayalı kural tabanlı öneri. Uygulamadan önce tarladaki koşulları kontrol edin.",
  "Spraying": "İlaçlama",
  "Field work": "Tarla işleri",
  "Frost": "Don",
  "Rain likely within 6 hours ({p}%)": "6 saat içinde yağış olası (%{p})",
  "Too windy ({w} km/h): spray drift":
      "Rüzgâr çok kuvvetli ({w} km/s): ilaç sürüklenir",
  "Possible, but prefer calm early morning or evening hours":
      "Yapılabilir; rüzgârsız sabah erken ya da akşam saatlerini tercih edin",
  "Low wind, no rain expected": "Rüzgâr hafif, yağış beklenmiyor",
  "Rain expected ({p}%): postpone": "Yağış bekleniyor (%{p}): erteleyin",
  "Hot day ({t} °C): irrigate early morning or evening":
      "Sıcak gün ({t} °C): sabah erken ya da akşam sulayın",
  "No significant rain expected": "Kayda değer yağış beklenmiyor",
  "Rain likely in 12 hours ({p}%)": "12 saat içinde yağış olası (%{p})",
  "Some rain possible ({p}%)": "Hafif yağış ihtimali var (%{p})",
  "Dry conditions expected": "Kuru hava bekleniyor",
  "Frost risk: {t} °C at {when} (threshold {th} °C)":
      "Don riski: {when} saatinde {t} °C (eşik {th} °C)",
  "Close to the frost threshold: lowest {t} °C at {when}":
      "Don eşiğine yakın: en düşük {t} °C ({when})",
  "No frost expected (lowest {t} °C)": "Don beklenmiyor (en düşük {t} °C)",
  // Frost alerts
  "Frost alerts": "Don uyarıları",
  "{crop} garden": "{crop} bahçesi",
  "Garden location": "Bahçe konumu",
  "Not set · uses the place on the Dashboard":
      "Ayarlanmadı · ana sayfadaki yer kullanılıyor",
  "Use my current location (stand in the garden)":
      "Şu anki konumumu kullan (bahçedeyken seçin)",
  "Follow the place on the Dashboard": "Ana sayfadaki yeri kullan",
  "Weekly water budget": "Haftalık su bütçesi",
  "No published water data for this crop.":
      "Bu ürün için yayımlanmış su ihtiyacı verisi yok.",
  "Water budget needs the forecast · Retry":
      "Su bütçesi için tahmin gerekli · Tekrar dene",
  "Resting season: this crop normally needs no irrigation now.":
      "Dinlenme dönemi: bu ürün şu an normalde sulama istemez.",
  "irrigation for 7 days with drip": "damla sulamayla 7 günlük su",
  "Crop use {c} · forecast rain {r}":
      "Ürünün tüketimi {c} · beklenen yağış {r}",
  "Rain saves about {v} of irrigation":
      "Yağmur yaklaşık {v} sulama suyu kazandırıyor",
  "Upper estimate for a full-grown crop (FAO-56). Soil moisture and past rain are not included; check the soil before irrigating.": "Gelişmiş ürün için üst tahmindir (FAO-56). Toprak nemi ve geçmiş yağış hesaba katılmaz; sulamadan önce toprağı kontrol edin.",
  "Rain expected: postpone irrigation": "Yağmur bekleniyor: sulamayı erteleyin",
  "{crop} · planned {time} · rain chance {p}%, about {mm} mm":
      "{crop} · plan {time} · yağış olasılığı %{p}, yaklaşık {mm} mm",
  "Irrigation rain alerts": "Sulama yağmur uyarısı",
  "Suggests postponing planned irrigation when rain is expected":
      "Planlı sulamadan önce yağmur bekleniyorsa ertelemenizi önerir",
  "Background check every few hours for your gardens":
      "Bahçeleriniz için birkaç saatte bir arka planda kontrol",
  "Notifications are not allowed": "Bildirim izni verilmedi",
  "Frost risk": "Don riski",
  "{t} °C expected at {when} for {crop} (threshold {th} °C)":
      "{crop} için {when} saatinde {t} °C bekleniyor (eşik {th} °C)",
  // Crop catalogue
  "Crop catalogue": "Ürün kataloğu",
  "{n} crops grown in Cyprus, by category":
      "Kıbrıs'ta yetişen {n} ürün, kategorilere göre",
  "Choose from the catalogue": "Katalogdan seç",
  "Search crops": "Ürün ara",
  "No crop found. You can still type any name with Add New Crop.": "Ürün bulunamadı. Yeni ürün ekle düğmesiyle istediğiniz adı yazabilirsiniz.",
  "Frost threshold {th} °C (approx.)": "Don eşiği {th} °C (yaklaşık)",
  "Frost thresholds are rules of thumb. Months are shown only where a source for Cyprus was found.": "Don eşikleri genel kurallardır. Aylar yalnızca Kıbrıs için kaynak bulunan ürünlerde gösterilir.",
  "Citrus": "Narenciye",
  "Olive, carob and nuts": "Zeytin, keçiboynuzu ve kuruyemiş",
  "Orchard fruit": "Meyve ağaçları",
  "Grapes, berries and subtropical fruit":
      "Üzüm, çilek ve subtropikal meyveler",
  "Summer vegetables": "Yazlık sebzeler",
  "Winter and leafy vegetables": "Kışlık ve yapraklı sebzeler",
  "Root and bulb crops": "Kök ve soğanlı ürünler",
  "Legumes": "Baklagiller",
  "Cereals, forage and field crops": "Tahıl, yem ve tarla bitkileri",
  "Herbs and aromatic plants": "Otlar ve aromatik bitkiler",
  "Farmer": "Çiftçi",
  "Izmir": "İzmir",
  "Istanbul": "İstanbul",
  "Nicosia": "Lefkoşa",
  "Kyrenia": "Girne",
  "Famagusta": "Gazimağusa",
  "Morphou": "Güzelyurt",
  "Iskele": "İskele",
  "Limassol": "Limasol",
  "Larnaca": "Larnaka",
  "Paphos": "Baf",
  "Weather in this region": "Bu bölgede hava",
  "Region weather unavailable · Retry":
      "Bölgenin havası alınamadı · Tekrar dene",
  "Lowest in 48 hours: {t} °C": "48 saatte en düşük: {t} °C",
  "No frost risk · threshold {th} °C": "Don riski yok · eşik {th} °C",
  "Near frost threshold · {th} °C": "Don eşiğine yakın · {th} °C",
  "Frost risk · threshold {th} °C": "Don riski · eşik {th} °C",
  "Forecast for the marked point, next 48 hours. Frost thresholds are approximate.": "İşaretli noktanın 48 saatlik tahminine göredir. Don eşikleri yaklaşıktır.",
  "Cyprus crop map": "Kıbrıs ürün haritası",
  "Which crops suit which region": "Hangi bölgeye hangi ürün uygun",
  "Tap a region to see crops commonly grown there.":
      "Bir bölgeye dokunun, orada yaygın yetiştirilen ürünleri görün.",
  "Month by month": "Ay ay ekim ve hasat",
  "Sowing or planting": "Ekim/dikim",
  "Previous month": "Önceki ay",
  "Next month": "Sonraki ay",
  "None of the listed crops": "Listedeki ürünlerden yok",
  "Approximate months from published sources; they vary with variety and altitude. Months are shown only for crops with a source for Cyprus.": "Aylar yayımlanmış kaynaklardan alınmıştır ve yaklaşıktır; çeşide ve yüksekliğe göre değişir. Yalnızca Kıbrıs için kaynak bulunan ürünlerin ayları gösterilir.",
  "Low water need": "Az su ister",
  "Medium water need": "Orta düzeyde su ister",
  "High water need": "Çok su ister",
  "On your farm": "Çiftliğinizde",
  "General regional information on a simplified map. Soil, water and local conditions decide what grows well on your plot; check with your agriculture office.": "Şematik harita üzerinde genel bölge bilgisidir. Tarlanızda neyin iyi yetişeceğini toprak, su ve yerel koşullar belirler; tarım dairenize danışın.",
  "Morphou plain": "Güzelyurt ovası",
  "Mesaoria plain": "Mesarya ovası",
  "Kyrenia coast": "Girne sahili",
  "Karpas peninsula": "Karpaz yarımadası",
  "Red soil villages": "Kırmızı topraklar",
  "Troodos mountains": "Trodos dağları",
  "Paphos coast": "Baf sahili",
  "The island's main citrus area. Irrigated orchards; groundwater salinity is a concern.": "Adanın başlıca narenciye bölgesi. Bahçeler sulanır; yeraltı suyunun tuzlanması önemli bir sorundur.",
  "Wide, dry central plain. Mostly rain-fed cereals sown in autumn and harvested in spring.": "Geniş ve kurak orta ova. Çoğunlukla sonbaharda ekilip ilkbaharda hasat edilen, yağmura dayalı tahıllar.",
  "Narrow coastal strip north of the Kyrenia mountains, milder and more humid than the plain.": "Beşparmak Dağları'nın kuzeyindeki dar kıyı şeridi; ovaya göre daha ılıman ve nemli.",
  "Traditional dry farming with little irrigation; olive and carob groves among fields.": "Az sulamayla geleneksel kuru tarım; tarlaların arasında zeytin ve keçiboynuzu bahçeleri.",
  "Red soils in the south-east, known for spring and autumn potatoes grown with irrigation.": "Güneydoğudaki kırmızı topraklar; sulamayla yetiştirilen ilkbahar ve sonbahar patatesiyle bilinir.",
  "Cool slopes with vineyards and orchards; frost is more likely here than on the coast.": "Bağ ve meyve bahçeleriyle serin yamaçlar; don riski kıyıya göre daha yüksektir.",
  "The mildest winters on the island, suited to subtropical fruit with irrigation.":
      "Adanın en ılık kışları; sulamayla subtropikal meyvelere uygundur.",
  "Could not save changes on this device. Please try again.":
      "Değişiklikler cihaza kaydedilemedi. Tekrar deneyin.",
  "Choose a city on Dashboard. Add your crops and plan farm work on Crop. Open Weather to review or edit your calendar. Your profile and notes are saved on this device.": "Ana sayfadan şehri seçin. Ürün ekranında ürünlerinizi ekleyip işlerinizi planlayın. Hava ekranından takviminizi yönetin. Profil ve notlarınız bu cihaza kaydedilir.",
};
