import 'dart:math';

import 'package:intl/intl.dart';

final _random = Random.secure();
final _integerFormat = NumberFormat.decimalPattern('en_US');
final _dateFormat = DateFormat('MMM d, y', 'en_US');

String newId() => List.generate(
  8,
  (_) => _random.nextInt(0x10000).toRadixString(16).padLeft(4, '0'),
).join();

String tidy(String text) => text.trim().replaceAll(RegExp(r'\s+'), ' ');

enum DiningArea {
  davaoCity('Davao City', 'Davao City, Philippines'),
  tagum('Tagum City', 'Tagum City, Davao del Norte'),
  maco('Maco', 'Maco, Davao de Oro'),
  panabo('Panabo City', 'Panabo City, Davao del Norte'),
  carmen('Carmen', 'Carmen, Davao del Norte'),
  digos('Digos City', 'Digos City, Davao del Sur'),
  mabini('Mabini', 'Mabini, Davao de Oro'),
  pantukan('Pantukan', 'Pantukan, Davao de Oro');

  const DiningArea(this.label, this.mapsLocation);

  static const defaultArea = davaoCity;

  final String label;
  final String mapsLocation;

  static DiningArea? fromText(String? value) {
    final text = tidy(value ?? '').toLowerCase();
    for (final area in values) {
      if (text == area.label.toLowerCase() ||
          text == area.mapsLocation.toLowerCase()) {
        return area;
      }
    }
    return switch (text) {
      'davao' || 'davao city, davao del sur' => davaoCity,
      'tagum' || 'tagum, davao del norte' => tagum,
      'panabo' || 'panabo, davao del norte' => panabo,
      'digos' || 'digos, davao del sur' => digos,
      'maco, compostela valley' => maco,
      'mabini, compostela valley' => mabini,
      'pantukan, compostela valley' => pantukan,
      _ => null,
    };
  }
}

String pesos(int amount) => '₱${_integerFormat.format(amount)}';

String formatSpend(int centavos) {
  final amount = pesos(centavos ~/ 100);
  final cents = centavos % 100;
  return cents == 0 ? amount : '$amount.${'$cents'.padLeft(2, '0')}';
}

String dayKey(DateTime day) =>
    DateTime(day.year, day.month, day.day).toIso8601String().substring(0, 10);

String formatDay(DateTime day) => _dateFormat.format(day);

class MenuDish {
  const MenuDish({
    required this.name,
    this.tags = const [],
    this.minimum,
    this.maximum,
    this.startingAt = false,
  });

  factory MenuDish.fromJson(Map<String, dynamic> json) => MenuDish(
    name: json['name'] as String,
    tags: List<String>.from(json['tags'] as List? ?? const []),
    minimum: json['minPhp'] as int?,
    maximum: json['maxPhp'] as int?,
    startingAt: json['fromPhp'] as bool? ?? false,
  );

  final String name;
  final List<String> tags;
  final int? minimum;
  final int? maximum;
  final bool startingAt;

  String? get price {
    final low = minimum;
    final high = maximum;
    if (low == null) return null;
    if (startingAt && high == null) return 'From ${pesos(low)}';
    return high == null || high == low
        ? pesos(low)
        : '${pesos(low)}–${pesos(high)}';
  }
}

class Place {
  const Place({
    required this.id,
    required this.name,
    required this.area,
    this.branch = '',
    this.neighborhood = '',
    this.address = '',
    this.mapsLink,
    this.menuSource,
    this.checkedOn,
    this.menu = const [],
    this.sample = false,
  });

  factory Place.fromJson(Map<String, dynamic> json) => Place(
    id: json['id'] as String,
    name: json['name'] as String,
    area: json['area'] as String,
    branch: json['branch'] as String? ?? '',
    neighborhood: json['neighborhood'] as String? ?? '',
    address: json['address'] as String? ?? '',
    mapsLink: json['mapsLink'] as String?,
    menuSource: json['menuSource'] as String?,
    checkedOn: json['checkedOn'] as String?,
    menu: (json['dishes'] as List? ?? const [])
        .map((dish) => MenuDish.fromJson(dish as Map<String, dynamic>))
        .toList(growable: false),
    sample: json['sample'] as bool? ?? false,
  );

  final String id;
  final String name;
  final String area;
  final String branch;
  final String neighborhood;
  final String address;
  final String? mapsLink;
  final String? menuSource;
  final String? checkedOn;
  final List<MenuDish> menu;
  final bool sample;

  String get branchName => branch.isEmpty ? name : '$name · $branch';

  String get location => <String>[
    branch,
    DiningArea.fromText(area)?.label ?? area,
  ].where((part) => part.isNotEmpty).toSet().join(' · ');

  Map<String, Object?> toLocalRecord() => {
    'id': id,
    'name': name,
    'area': area,
    'branch': branch,
    'neighborhood': neighborhood,
    'address': address,
    'mapsLink': mapsLink,
    'sample': sample,
  };
}

class DishTag {
  const DishTag({required this.id, required this.placeId, required this.name});

  factory DishTag.fromJson(String id, Map<String, dynamic> json) => DishTag(
    id: id,
    placeId: json['placeId'] as String,
    name: json['name'] as String,
  );

  final String id;
  final String placeId;
  final String name;

  Map<String, Object?> toJson() => {'placeId': placeId, 'name': name};
}

class VisitDish {
  const VisitDish({
    required this.id,
    required this.name,
    required this.orderAgain,
  });

  final String id;
  final String name;
  final bool orderAgain;

  Map<String, Object?> toJson(String visitId, int position) => {
    'visitId': visitId,
    'position': position,
    'name': name,
    'orderAgain': orderAgain,
  };
}

class Visit {
  const Visit({
    required this.id,
    required this.placeId,
    required this.day,
    required this.createdAt,
    required this.dishes,
    this.note = '',
    this.spendCentavos,
    this.photoVersion,
  });

  factory Visit.fromJson(
    String id,
    Map<String, dynamic> json,
    List<VisitDish> dishes,
  ) => Visit(
    id: id,
    placeId: json['placeId'] as String,
    day: DateTime.parse(json['day'] as String),
    createdAt: json['createdAt'] as int,
    dishes: dishes,
    note: json['note'] as String? ?? '',
    spendCentavos: json['spendCentavos'] as int?,
    photoVersion: json['photoVersion'] as int?,
  );

  final String id;
  final String placeId;
  final DateTime day;
  final int createdAt;
  final List<VisitDish> dishes;
  final String note;
  final int? spendCentavos;
  final int? photoVersion;

  Map<String, Object?> toJson({required int? storedPhotoVersion}) => {
    'placeId': placeId,
    'day': dayKey(day),
    'createdAt': createdAt,
    'note': note,
    'spendCentavos': spendCentavos,
    'photoVersion': storedPhotoVersion,
  };
}
