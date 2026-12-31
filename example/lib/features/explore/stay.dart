import 'package:flutter/material.dart';

import '../../core/app_strings.dart';

enum StayCategory {
  culture(Icons.temple_buddhist_outlined),
  beach(Icons.beach_access_outlined),
  mountain(Icons.landscape_outlined);

  const StayCategory(this.icon);
  final IconData icon;

  String labelOf(AppStrings s) => switch (this) {
    culture => s.culture,
    beach => s.beach,
    mountain => s.mountain,
  };
}

enum PlaceType {
  family,
  retreat;

  String labelOf(AppStrings s) => switch (this) {
    family => s.family,
    retreat => s.retreat,
  };
}

enum Amenity {
  pool(Icons.pool_outlined),
  spa(Icons.spa_outlined),
  chef(Icons.restaurant_outlined),
  views(Icons.visibility_outlined),
  onsen(Icons.hot_tub_outlined),
  wifi(Icons.wifi);

  const Amenity(this.icon);
  final IconData icon;

  String labelOf(AppStrings s) => switch (this) {
    pool => s.pool,
    spa => s.spa,
    chef => s.chef,
    views => s.views,
    onsen => s.onsen,
    wifi => s.wifi,
  };
}

enum Country {
  japan,
  indonesia,
  switzerland,
  greece,
  morocco,
  canada;

  String labelOf(AppStrings s) => switch (this) {
    japan => s.japan,
    indonesia => s.indonesia,
    switzerland => s.switzerland,
    greece => s.greece,
    morocco => s.morocco,
    canada => s.canada,
  };
}

@immutable
class Stay {
  const Stay({
    required this.id,
    required this.name,
    required this.city,
    required this.country,
    required this.category,
    required this.type,
    required this.price,
    required this.rating,
    required this.maxGuests,
    required this.amenities,
    required this.instantBook,
    required this.host,
    required this.colors,
    required this.icon,
  });

  final String id;
  final String name;
  final String city;
  final Country country;
  final StayCategory category;
  final PlaceType type;

  /// Price per night in USD.
  final int price;
  final double rating;
  final int maxGuests;
  final Set<Amenity> amenities;
  final bool instantBook;
  final String host;

  /// Gradient used as the stay's picture (no network images needed).
  final List<Color> colors;
  final IconData icon;

  /// "City, Country" in the app's language.
  String placeOf(AppStrings s) => '$city, ${country.labelOf(s)}';
}

/// What the Filters sheet chooses.
@immutable
class StayFilter {
  const StayFilter({
    this.maxPrice,
    this.type,
    this.guests = 1,
    this.amenities = const {},
    this.instantBook = false,
  });

  static const StayFilter none = StayFilter();

  /// Null = any price.
  final int? maxPrice;

  /// Null = any type.
  final PlaceType? type;
  final int guests;
  final Set<Amenity> amenities;
  final bool instantBook;

  bool get isEmpty =>
      maxPrice == null &&
      type == null &&
      guests == 1 &&
      amenities.isEmpty &&
      !instantBook;

  bool matches(Stay s) =>
      (maxPrice == null || s.price <= maxPrice!) &&
      (type == null || s.type == type) &&
      s.maxGuests >= guests &&
      s.amenities.containsAll(amenities) &&
      (!instantBook || s.instantBook);

  StayFilter copyWith({
    int? Function()? maxPrice,
    PlaceType? Function()? type,
    int? guests,
    Set<Amenity>? amenities,
    bool? instantBook,
  }) => StayFilter(
    maxPrice: maxPrice != null ? maxPrice() : this.maxPrice,
    type: type != null ? type() : this.type,
    guests: guests ?? this.guests,
    amenities: amenities ?? this.amenities,
    instantBook: instantBook ?? this.instantBook,
  );
}

/// Price range of the Filters sheet slider (USD per night).
abstract final class StayPrices {
  static const int min = 100;
  static const int max = 1000;
  static const int step = 50;
}

String formatPrice(int usd) => '\$$usd';

String perNight(AppStrings s, int usd) => '${formatPrice(usd)} ${s.perNight}';

const List<Stay> sampleStays = [
  Stay(
    id: 'kyoto-ryokan',
    name: 'Momiji Ryokan',
    city: 'Kyoto',
    country: Country.japan,
    category: StayCategory.culture,
    type: PlaceType.retreat,
    price: 720,
    rating: 4.97,
    maxGuests: 2,
    amenities: {Amenity.onsen, Amenity.chef, Amenity.views, Amenity.spa},
    instantBook: true,
    host: 'Haruka Tanaka',
    colors: [Color(0xFFB45309), Color(0xFF7C2D12)],
    icon: Icons.temple_buddhist_outlined,
  ),
  Stay(
    id: 'bali-villa',
    name: 'Cliffside Villa',
    city: 'Uluwatu, Bali',
    country: Country.indonesia,
    category: StayCategory.beach,
    type: PlaceType.family,
    price: 340,
    rating: 4.88,
    maxGuests: 6,
    amenities: {Amenity.pool, Amenity.views, Amenity.wifi, Amenity.chef},
    instantBook: true,
    host: 'Made Wirawan',
    colors: [Color(0xFF0EA5E9), Color(0xFF0F766E)],
    icon: Icons.beach_access_outlined,
  ),
  Stay(
    id: 'alps-chalet',
    name: 'Alpine Chalet',
    city: 'Zermatt',
    country: Country.switzerland,
    category: StayCategory.mountain,
    type: PlaceType.family,
    price: 910,
    rating: 4.92,
    maxGuests: 8,
    amenities: {Amenity.spa, Amenity.views, Amenity.wifi},
    instantBook: false,
    host: 'Lena Fischer',
    colors: [Color(0xFF6366F1), Color(0xFF1E3A8A)],
    icon: Icons.landscape_outlined,
  ),
  Stay(
    id: 'santorini-cave',
    name: 'Caldera Cave House',
    city: 'Oia, Santorini',
    country: Country.greece,
    category: StayCategory.beach,
    type: PlaceType.retreat,
    price: 480,
    rating: 4.85,
    maxGuests: 2,
    amenities: {Amenity.pool, Amenity.views},
    instantBook: true,
    host: 'Nikos Pappas',
    colors: [Color(0xFF38BDF8), Color(0xFF6366F1)],
    icon: Icons.wb_sunny_outlined,
  ),
  Stay(
    id: 'marrakech-riad',
    name: 'Riad Yasmine',
    city: 'Marrakech',
    country: Country.morocco,
    category: StayCategory.culture,
    type: PlaceType.family,
    price: 190,
    rating: 4.79,
    maxGuests: 5,
    amenities: {Amenity.pool, Amenity.chef, Amenity.wifi},
    instantBook: false,
    host: 'Yasmine Alaoui',
    colors: [Color(0xFFF97316), Color(0xFFBE123C)],
    icon: Icons.villa_outlined,
  ),
  Stay(
    id: 'banff-cabin',
    name: 'Lakeside Cabin',
    city: 'Banff',
    country: Country.canada,
    category: StayCategory.mountain,
    type: PlaceType.retreat,
    price: 260,
    rating: 4.9,
    maxGuests: 4,
    amenities: {Amenity.views, Amenity.wifi},
    instantBook: true,
    host: 'Owen Clarke',
    colors: [Color(0xFF10B981), Color(0xFF065F46)],
    icon: Icons.cabin_outlined,
  ),
];
