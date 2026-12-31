import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// User-facing texts of the example app, in English and Indonesian.
///
/// Read them with `AppStrings.of(context)`; the language follows the
/// device or the choice in Settings > Language. Every language implements
/// every text, so the app never mixes languages.
abstract class AppStrings {
  const AppStrings();

  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings)!;

  static const LocalizationsDelegate<AppStrings> delegate = _Delegate();

  static const supportedLocales = [Locale('en'), Locale('id')];

  static const appName = 'Glass Stays';

  // Language names stay in their own language (as in system settings).
  static const english = 'English';
  static const indonesian = 'Indonesia';

  // Navigation
  String get tabExplore;
  String get tabSaved;
  String get tabControls;
  String get tabSettings;

  // Explore
  String get searchHint;
  String get all;
  String get sortByPrice;
  String get filters;
  String get profile;
  String get perNight;
  String get noResults;
  String get clearFilters;
  String get save;
  String get unsave;

  // Stay data
  String get culture;
  String get beach;
  String get mountain;
  String get family;
  String get retreat;
  String get pool;
  String get spa;
  String get chef;
  String get views;
  String get onsen;
  String get wifi;
  String get japan;
  String get indonesia;
  String get switzerland;
  String get greece;
  String get morocco;
  String get canada;

  // Filters sheet
  String get maxPrice;
  String get any;
  String get placeType;
  String get guests;
  String get amenities;
  String get instantBook;
  String get instantBookHint;
  String get clear;
  String get close;
  String get fewerGuests;
  String get moreGuests;
  String staysAvailable(int n);
  String showStays(int n);
  String guestCount(int n);

  // Detail
  String get back;
  String get offers;
  String get hostedBy;
  String get message;
  String get goodToKnow;
  String get checkInOut;
  String get checkInOutBody;
  String get houseRules;
  String get houseRulesBody;
  String get cancellation;
  String get cancellationBody;
  String get reserve;
  String get reserved;
  String reservedBody(String stay);
  String get messageSent;
  String get ok;
  String datesGuests(int guests);

  // Saved
  String get savedEmpty;
  String get savedEmptyHint;
  String get browseStays;

  // Controls
  String get segmented;
  String get day;
  String get week;
  String get month;
  String get switches;
  String get notifications;
  String get lowPower;
  String get sliders;
  String get continuous;
  String get stepped;
  String get buttons;
  String get regularGlass;
  String get like;
  String get prominent;
  String get progress;
  String get uploading;
  String get syncing;
  String get tapped;
  String percent(double v) => '${(v * 100).round()}%';
  String onOff(bool v) => v ? on : off;

  // Settings
  String get theme;
  String get system;
  String get light;
  String get dark;
  String get language;
  String get glass;
  String get appearance;
  String get look;
  String get liquidGlass;
  String get standard;
  String get transparency;
  String get blur;
  String get on;
  String get off;
  String get dialogs;
  String get showDialog;
  String get dialogTitle;
  String get dialogBody;
}

class _Delegate extends LocalizationsDelegate<AppStrings> {
  const _Delegate();

  @override
  bool isSupported(Locale locale) => AppStrings.supportedLocales.any(
    (l) => l.languageCode == locale.languageCode,
  );

  @override
  Future<AppStrings> load(Locale locale) => SynchronousFuture(
    locale.languageCode == 'id' ? const _Id() : const _En(),
  );

  @override
  bool shouldReload(_Delegate old) => false;
}

class _En extends AppStrings {
  const _En();

  @override
  String get tabExplore => 'Explore';
  @override
  String get tabSaved => 'Saved';
  @override
  String get tabControls => 'Controls';
  @override
  String get tabSettings => 'Settings';

  @override
  String get searchHint => 'Search destinations…';
  @override
  String get all => 'All';
  @override
  String get sortByPrice => 'Sort by price';
  @override
  String get filters => 'Filters';
  @override
  String get profile => 'Profile';
  @override
  String get perNight => '/ night';
  @override
  String get noResults => 'No stays match these filters';
  @override
  String get clearFilters => 'Clear filters';
  @override
  String get save => 'Save';
  @override
  String get unsave => 'Remove from saved';

  @override
  String get culture => 'Culture';
  @override
  String get beach => 'Beach';
  @override
  String get mountain => 'Mountain';
  @override
  String get family => 'Family';
  @override
  String get retreat => 'Retreat';
  @override
  String get pool => 'Pool';
  @override
  String get spa => 'Spa';
  @override
  String get chef => 'Chef';
  @override
  String get views => 'Views';
  @override
  String get onsen => 'Private Onsen';
  @override
  String get wifi => 'Fast Wi-Fi';
  @override
  String get japan => 'Japan';
  @override
  String get indonesia => 'Indonesia';
  @override
  String get switzerland => 'Switzerland';
  @override
  String get greece => 'Greece';
  @override
  String get morocco => 'Morocco';
  @override
  String get canada => 'Canada';

  @override
  String get maxPrice => 'Max price per night';
  @override
  String get any => 'Any';
  @override
  String get placeType => 'Place type';
  @override
  String get guests => 'Guests';
  @override
  String get amenities => 'Amenities';
  @override
  String get instantBook => 'Instant Book';
  @override
  String get instantBookHint => 'Book without waiting for the host';
  @override
  String get clear => 'Clear';
  @override
  String get close => 'Close';
  @override
  String get fewerGuests => 'Fewer guests';
  @override
  String get moreGuests => 'More guests';
  @override
  String staysAvailable(int n) => '$n ${n == 1 ? 'stay' : 'stays'} available';
  @override
  String showStays(int n) => 'Show $n ${n == 1 ? 'stay' : 'stays'}';
  @override
  String guestCount(int n) => '$n ${n == 1 ? 'guest' : 'guests'}';

  @override
  String get back => 'Back';
  @override
  String get offers => 'What this place offers';
  @override
  String get hostedBy => 'HOSTED BY';
  @override
  String get message => 'Message';
  @override
  String get goodToKnow => 'Good to know';
  @override
  String get checkInOut => 'Check-in & check-out';
  @override
  String get checkInOutBody =>
      'Check-in after 3:00 PM, check-out before 11:00 AM.';
  @override
  String get houseRules => 'House rules';
  @override
  String get houseRulesBody =>
      'No smoking, no parties, quiet hours after 10 PM.';
  @override
  String get cancellation => 'Cancellation';
  @override
  String get cancellationBody =>
      'Free cancellation up to 7 days before check-in.';
  @override
  String get reserve => 'Reserve';
  @override
  String get reserved => 'Reservation requested';
  @override
  String reservedBody(String stay) =>
      'The host of $stay will confirm your stay soon.';
  @override
  String get messageSent => 'Message sent to the host';
  @override
  String get ok => 'OK';
  @override
  String datesGuests(int guests) => 'Jan 12 – Jan 16 · ${guestCount(guests)}';

  @override
  String get savedEmpty => 'No saved stays yet';
  @override
  String get savedEmptyHint => 'Tap the heart on a stay to keep it here.';
  @override
  String get browseStays => 'Browse stays';

  @override
  String get segmented => 'SEGMENTED CONTROL';
  @override
  String get day => 'Day';
  @override
  String get week => 'Week';
  @override
  String get month => 'Month';
  @override
  String get switches => 'SWITCHES';
  @override
  String get notifications => 'Notifications';
  @override
  String get lowPower => 'Low Power Mode';
  @override
  String get sliders => 'SLIDERS';
  @override
  String get continuous => 'Continuous';
  @override
  String get stepped => 'Stepped (25%)';
  @override
  String get buttons => 'GLASS BUTTONS';
  @override
  String get regularGlass => 'Regular Glass';
  @override
  String get like => 'Like';
  @override
  String get prominent => 'Prominent';
  @override
  String get progress => 'PROGRESS';
  @override
  String get uploading => 'Uploading';
  @override
  String get syncing => 'Syncing…';
  @override
  String get tapped => 'Tapped';

  @override
  String get theme => 'THEME';
  @override
  String get system => 'System';
  @override
  String get light => 'Light';
  @override
  String get dark => 'Dark';
  @override
  String get language => 'LANGUAGE';
  @override
  String get glass => 'GLASS';
  @override
  String get appearance => 'Appearance';
  @override
  String get look => 'Look';
  @override
  String get liquidGlass => 'Liquid Glass';
  @override
  String get standard => 'Standard';
  @override
  String get transparency => 'Transparency';
  @override
  String get blur => 'Blur';
  @override
  String get on => 'On';
  @override
  String get off => 'Off';
  @override
  String get dialogs => 'DIALOGS';
  @override
  String get showDialog => 'Show glass dialog';
  @override
  String get dialogTitle => 'Glass dialog';
  @override
  String get dialogBody =>
      'The page behind the dialog shows through the glass.';
}

class _Id extends AppStrings {
  const _Id();

  @override
  String get tabExplore => 'Jelajah';
  @override
  String get tabSaved => 'Disimpan';
  @override
  String get tabControls => 'Kontrol';
  @override
  String get tabSettings => 'Pengaturan';

  @override
  String get searchHint => 'Cari destinasi…';
  @override
  String get all => 'Semua';
  @override
  String get sortByPrice => 'Urutkan menurut harga';
  @override
  String get filters => 'Filter';
  @override
  String get profile => 'Profil';
  @override
  String get perNight => '/ malam';
  @override
  String get noResults => 'Tidak ada penginapan yang cocok dengan filter ini';
  @override
  String get clearFilters => 'Hapus filter';
  @override
  String get save => 'Simpan';
  @override
  String get unsave => 'Hapus dari simpanan';

  @override
  String get culture => 'Budaya';
  @override
  String get beach => 'Pantai';
  @override
  String get mountain => 'Gunung';
  @override
  String get family => 'Keluarga';
  @override
  String get retreat => 'Peristirahatan';
  @override
  String get pool => 'Kolam renang';
  @override
  String get spa => 'Spa';
  @override
  String get chef => 'Koki';
  @override
  String get views => 'Pemandangan';
  @override
  String get onsen => 'Onsen pribadi';
  @override
  String get wifi => 'Wi-Fi cepat';
  @override
  String get japan => 'Jepang';
  @override
  String get indonesia => 'Indonesia';
  @override
  String get switzerland => 'Swiss';
  @override
  String get greece => 'Yunani';
  @override
  String get morocco => 'Maroko';
  @override
  String get canada => 'Kanada';

  @override
  String get maxPrice => 'Harga maks. per malam';
  @override
  String get any => 'Bebas';
  @override
  String get placeType => 'Jenis tempat';
  @override
  String get guests => 'Tamu';
  @override
  String get amenities => 'Fasilitas';
  @override
  String get instantBook => 'Pesan Instan';
  @override
  String get instantBookHint => 'Pesan tanpa menunggu tuan rumah';
  @override
  String get clear => 'Hapus';
  @override
  String get close => 'Tutup';
  @override
  String get fewerGuests => 'Kurangi tamu';
  @override
  String get moreGuests => 'Tambah tamu';
  @override
  String staysAvailable(int n) => '$n penginapan tersedia';
  @override
  String showStays(int n) => 'Tampilkan $n penginapan';
  @override
  String guestCount(int n) => '$n tamu';

  @override
  String get back => 'Kembali';
  @override
  String get offers => 'Fasilitas tempat ini';
  @override
  String get hostedBy => 'TUAN RUMAH';
  @override
  String get message => 'Kirim pesan';
  @override
  String get goodToKnow => 'Perlu diketahui';
  @override
  String get checkInOut => 'Waktu masuk & keluar';
  @override
  String get checkInOutBody =>
      'Masuk setelah pukul 15.00, keluar sebelum pukul 11.00.';
  @override
  String get houseRules => 'Aturan rumah';
  @override
  String get houseRulesBody =>
      'Dilarang merokok dan berpesta, harap tenang setelah pukul 22.00.';
  @override
  String get cancellation => 'Pembatalan';
  @override
  String get cancellationBody =>
      'Pembatalan gratis hingga 7 hari sebelum tanggal masuk.';
  @override
  String get reserve => 'Pesan';
  @override
  String get reserved => 'Permintaan pemesanan terkirim';
  @override
  String reservedBody(String stay) =>
      'Tuan rumah $stay akan segera mengonfirmasi pemesanan Anda.';
  @override
  String get messageSent => 'Pesan terkirim ke tuan rumah';
  @override
  String get ok => 'OK';
  @override
  String datesGuests(int guests) => '12 – 16 Jan · ${guestCount(guests)}';

  @override
  String get savedEmpty => 'Belum ada penginapan yang disimpan';
  @override
  String get savedEmptyHint =>
      'Ketuk ikon hati pada penginapan untuk menyimpannya di sini.';
  @override
  String get browseStays => 'Lihat penginapan';

  @override
  String get segmented => 'KONTROL SEGMEN';
  @override
  String get day => 'Hari';
  @override
  String get week => 'Minggu';
  @override
  String get month => 'Bulan';
  @override
  String get switches => 'SAKELAR';
  @override
  String get notifications => 'Notifikasi';
  @override
  String get lowPower => 'Mode Daya Rendah';
  @override
  String get sliders => 'PENGGESER';
  @override
  String get continuous => 'Kontinu';
  @override
  String get stepped => 'Bertahap (25%)';
  @override
  String get buttons => 'TOMBOL KACA';
  @override
  String get regularGlass => 'Kaca Biasa';
  @override
  String get like => 'Suka';
  @override
  String get prominent => 'Menonjol';
  @override
  String get progress => 'PROGRES';
  @override
  String get uploading => 'Mengunggah';
  @override
  String get syncing => 'Menyinkronkan…';
  @override
  String get tapped => 'Diketuk';

  @override
  String get theme => 'TEMA';
  @override
  String get system => 'Sistem';
  @override
  String get light => 'Terang';
  @override
  String get dark => 'Gelap';
  @override
  String get language => 'BAHASA';
  @override
  String get glass => 'KACA';
  @override
  String get appearance => 'Tampilan';
  @override
  String get look => 'Gaya tampilan';
  @override
  String get liquidGlass => 'Liquid Glass';
  @override
  String get standard => 'Standar';
  @override
  String get transparency => 'Transparansi kaca';
  @override
  String get blur => 'Efek blur';
  @override
  String get on => 'Nyala';
  @override
  String get off => 'Mati';
  @override
  String get dialogs => 'DIALOG';
  @override
  String get showDialog => 'Tampilkan dialog kaca';
  @override
  String get dialogTitle => 'Dialog kaca';
  @override
  String get dialogBody => 'Halaman di belakang dialog terlihat menembus kaca.';
}
