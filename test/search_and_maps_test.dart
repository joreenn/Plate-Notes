import 'package:flutter_test/flutter_test.dart';
import 'package:plate_notes/maps.dart';
import 'package:plate_notes/models.dart';
import 'package:plate_notes/repository.dart';
import 'package:plate_notes/search.dart';

const _areaSearchExamples = [
  (DiningArea.davaoCity, 'Davao City', 'sisig', 'Davao City, Philippines'),
  (DiningArea.tagum, 'Tagum City', 'lechon', 'Tagum City, Davao del Norte'),
  (DiningArea.maco, 'Maco', 'barbecue', 'Maco, Davao de Oro'),
  (
    DiningArea.panabo,
    'Panabo City',
    'chicken inasal',
    'Panabo City, Davao del Norte',
  ),
  (DiningArea.carmen, 'Carmen', 'beef pares', 'Carmen, Davao del Norte'),
  (DiningArea.digos, 'Digos City', 'halo-halo', 'Digos City, Davao del Sur'),
  (DiningArea.mabini, 'Mabini', 'seafood', 'Mabini, Davao de Oro'),
  (DiningArea.pantukan, 'Pantukan', 'grilled fish', 'Pantukan, Davao de Oro'),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('normalizes capitalization, spacing, and the letchon spelling', () {
    expect(normalizeKeyword('  SIsIG \n\t SA  RADA  '), 'sisig sa rada');
    expect(normalizeKeyword('  LETCHON \t KAWALI  '), 'lechon kawali');
    expect(normalizeKeyword('Letchonaise'), 'letchonaise');
  });

  test(
    'letchon and lechon return the same catalog branches and dishes',
    () async {
      final catalog = await loadCatalog();
      List<PlaceMatch> search(String keyword) => searchPlaces(
        places: catalog,
        tags: [],
        visits: [],
        keyword: keyword,
        area: DiningArea.davaoCity,
      );
      final alias = search('LETCHON');
      final standard = search('  lechon  ');
      expect(standard, isNotEmpty);
      expect(
        alias.map((hit) => hit.place.id),
        standard.map((hit) => hit.place.id),
      );
      expect(
        alias.map((hit) => hit.firstDish!.dish.name),
        standard.map((hit) => hit.firstDish!.dish.name),
      );
      expect(
        standard.map((hit) => hit.place.id).toSet(),
        hasLength(standard.length),
      );
    },
  );

  test(
    'exact dishes rank ahead of partials and equal hits are alphabetical',
    () {
      const places = [
        Place(
          id: '1',
          name: 'Alden',
          area: 'Davao City',
          menu: [MenuDish(name: 'Sisig with rice')],
        ),
        Place(
          id: '2',
          name: 'Cora',
          area: 'Davao City',
          menu: [MenuDish(name: 'Sisig', minimum: 280)],
        ),
        Place(
          id: '3',
          name: 'Belen',
          area: 'Davao City',
          menu: [
            MenuDish(name: 'Sisig', minimum: 320),
            MenuDish(name: 'Sisig Bowl'),
          ],
        ),
      ];
      List<PlaceMatch> search(String keyword, [int? budget]) => searchPlaces(
        places: places,
        tags: [],
        visits: [],
        keyword: keyword,
        area: DiningArea.davaoCity,
        budget: budget,
      );
      expect(search('sisig').map((hit) => hit.place.id), ['3', '2', '1']);
      expect(search('sisi').map((hit) => hit.place.id), ['1', '3', '2']);
      expect(search('sisig', 300).map((hit) => hit.place.id), ['2']);
      expect(search('Belen').single.place.id, '3');
    },
  );

  test('discovery searches personal dishes only in the selected area', () {
    const place = Place(
      id: 'one',
      name: 'Test Cafe',
      neighborhood: 'Magugpo',
      area: 'Tagum City',
    );
    const otherPlace = Place(
      id: 'two',
      name: 'Cafe',
      branch: 'Davao Plaza',
      area: 'Digos City',
    );
    const tag = DishTag(id: 'tag', placeId: 'one', name: 'Chashu Bowl');
    final visit = Visit(
      id: 'visit',
      placeId: place.id,
      day: DateTime(2026, 12, 12),
      createdAt: 1,
      dishes: const [
        VisitDish(id: 'dish', name: 'Miso Ramen', orderAgain: true),
      ],
    );
    List<PlaceMatch> search(String keyword, DiningArea area) => searchPlaces(
      places: [place, otherPlace],
      tags: [tag],
      visits: [visit],
      keyword: keyword,
      area: area,
    );
    expect(
      search('chashu', DiningArea.tagum).single.firstDish!.source,
      DishSource.tag,
    );
    expect(
      search('miso', DiningArea.tagum).single.firstDish!.source,
      DishSource.journal,
    );
    expect(search('miso', DiningArea.maco), isEmpty);
    expect(search('', DiningArea.davaoCity), isEmpty);
    expect(search('', DiningArea.digos).single.place.id, otherPlace.id);
  });

  test('cravings combine words from the dish, tags, and restaurant', () {
    const place = Place(
      id: 'olengs',
      name: 'Oleng’s Café',
      area: 'Davao City',
      menu: [
        MenuDish(name: 'Beef Pares', tags: ['braised beef', 'rice bowl']),
        MenuDish(name: 'Pancit Bihon'),
      ],
    );
    List<PlaceMatch> search(String keyword) => searchPlaces(
      places: [place],
      tags: [],
      visits: [],
      keyword: keyword,
      area: DiningArea.davaoCity,
    );

    for (final keyword in [
      'Where can I get beef-páres in Davao City?',
      'Davao City pares',
      'braised beef rice bowl nearby',
      'pares at Olengs cafe',
    ]) {
      final result = search(keyword).single;
      expect(result.firstDish?.dish.name, 'Beef Pares', reason: keyword);
      expect(result.approximate, false, reason: keyword);
    }
    expect(search('pansit').single.firstDish?.dish.name, 'Pancit Bihon');
    expect(search('pares pancit'), isEmpty);
    expect(search('pares in Tagum'), isEmpty);
    expect(search('?'), isEmpty);
  });

  test('a single typo can recover a dish without bypassing area or budget', () {
    const places = [
      Place(
        id: 'davao',
        name: 'Pares House',
        area: 'Davao City',
        menu: [MenuDish(name: 'Beef Pares', minimum: 140)],
      ),
      Place(
        id: 'similar',
        name: 'French Bakery',
        area: 'Davao City',
        menu: [MenuDish(name: 'Paris Toast', minimum: 90)],
      ),
      Place(
        id: 'tagum',
        name: 'Pares House',
        area: 'Tagum City',
        menu: [MenuDish(name: 'Beef Pares', minimum: 90)],
      ),
    ];
    List<PlaceMatch> search(String keyword, [int? budget]) => searchPlaces(
      places: places,
      tags: [],
      visits: [],
      keyword: keyword,
      area: DiningArea.davaoCity,
      budget: budget,
    );

    for (final keyword in [
      'beef paers',
      'beef paress',
      'beef pres',
      'beef parez',
    ]) {
      final result = search(keyword).single;
      expect(result.place.id, 'davao', reason: keyword);
      expect(result.approximate, true, reason: keyword);
      expect(result.firstDish?.source, DishSource.menu, reason: keyword);
    }
    expect(search('pares').single.approximate, false);
    expect(search('pares', 100), isEmpty);
    expect(search('beef paers', 100), isEmpty);
    expect(search('beif paers'), isEmpty);
    expect(search('unlistedqzxv'), isEmpty);
  });

  test(
    'Google Maps URLs encode keywords and qualify similarly named areas',
    () {
      expect(
        dishMapsUrl('SISIG', DiningArea.davaoCity).toString(),
        'https://www.google.com/maps/search/?api=1&query=sisig%20in%20Davao%20City%2C%20Philippines',
      );
      final url = dishMapsUrl('  Ramen &  Gyoza ', DiningArea.maco);
      expect(url.queryParameters, {
        'api': '1',
        'query': 'ramen & gyoza in Maco, Davao de Oro',
      });
      expect(url.toString(), contains('ramen%20%26%20gyoza'));
      final branch = placeMapsUrl(
        const Place(
          id: '1',
          name: 'Noodles & Co.',
          branch: 'Rizal Avenue',
          area: 'Digos City',
        ),
      );
      expect(
        branch.queryParameters['query'],
        'Noodles & Co. Rizal Avenue in Digos City, Davao del Sur',
      );
      expect(
        dishMapsUrl('sisig', DiningArea.pantukan).queryParameters['query'],
        'sisig in Pantukan, Davao de Oro',
      );
      expect(
        dishMapsUrl(
          'Where can I get pares in Digos City?',
          DiningArea.digos,
        ).queryParameters['query'],
        'pares in Digos City, Davao del Sur',
      );
      expect(
        dishMapsUrl(
          'lechon in Tagum',
          DiningArea.tagum,
        ).queryParameters['query'],
        'lechon in Tagum City, Davao del Norte',
      );
    },
  );

  test('all eight area examples build the full Google Maps query', () {
    expect(DiningArea.defaultArea, DiningArea.davaoCity);
    expect(DiningArea.values, _areaSearchExamples.map((example) => example.$1));
    for (final (area, label, dish, location) in _areaSearchExamples) {
      expect(area.label, label);
      expect(DiningArea.fromText(location), area);
      final sample =
          '$dish in ${area == DiningArea.davaoCity ? label : location}';
      for (final keyword in [dish, sample]) {
        final url = dishMapsUrl(keyword, area);
        expect(url.host, 'www.google.com');
        expect(url.path, '/maps/search/');
        expect(url.queryParameters, {
          'api': '1',
          'query': '$dish in $location',
        }, reason: keyword);
      }
    }
  });

  test('regional cravings match menu dishes in Davao City', () async {
    final catalog = await loadCatalog();
    for (final dish in [
      'grilled tuna panga',
      'kinilaw',
      'sinuglaw',
      'chicken pastil',
      'durian ice cream',
      'pomelo',
      'seafood',
      'barbecue',
    ]) {
      final results = searchPlaces(
        places: catalog,
        tags: [],
        visits: [],
        keyword: dish,
        area: DiningArea.davaoCity,
      );
      expect(results, isNotEmpty, reason: dish);
      for (final result in results) {
        expect(result.place.area, 'Davao City', reason: dish);
        expect(result.approximate, false, reason: dish);
        expect(result.firstDish?.source, DishSource.menu, reason: dish);
      }
    }
  });

  test(
    'qualified area examples find sourced dishes where coverage is available',
    () async {
      final catalog = await loadCatalog();
      for (final (area, _, dish, location) in _areaSearchExamples) {
        final results = searchPlaces(
          places: catalog,
          tags: [],
          visits: [],
          keyword: '$dish in $location',
          area: area,
        );
        if (area != DiningArea.carmen && area != DiningArea.maco) {
          expect(results, isNotEmpty, reason: '$dish in $location');
        }
        for (final result in results) {
          expect(result.place.area, area.label);
          expect(result.approximate, false, reason: '$dish in $location');
          expect(result.firstDish?.source, DishSource.menu);
        }
      }
    },
  );

  test('Carmen beef pares can come from a local journal entry', () {
    const place = Place(
      id: 'local-carmen',
      name: 'Test Eatery',
      area: 'Carmen',
    );
    final meal = Visit(
      id: 'visit',
      placeId: place.id,
      day: DateTime(2026, 12, 13),
      createdAt: 1,
      dishes: const [
        VisitDish(id: 'dish', name: 'Beef Pares', orderAgain: true),
      ],
    );
    List<PlaceMatch> search(DiningArea area) => searchPlaces(
      places: [place],
      tags: [],
      visits: [meal],
      keyword: 'beef pares',
      area: area,
    );
    final hit = search(DiningArea.carmen).single;
    expect(hit.firstDish?.source, DishSource.journal);
    expect(hit.place.id, place.id);
    expect(search(DiningArea.panabo), isEmpty);
  });

  test('validates secure Google Maps share links', () {
    const share = 'https://maps.app.goo.gl/Example1';
    const full = 'https://www.google.com/maps/place/A+Cafe/';
    expect(validatedMapsLink(' $share '), Uri.parse(share));
    expect(validatedMapsLink(full), Uri.parse(full));
    expect(validatedMapsLink('https://maps.google.com/?q=Tagum'), isNotNull);
    for (final url in [
      'http://maps.app.goo.gl/Example1',
      'https://maps.app.goo.gl.attacker.example/abc',
      'https://www.google.com/search?q=cafe',
      'https://other.example@www.google.com/maps/',
      'https://www.google.com:9000/maps/',
    ]) {
      expect(validatedMapsLink(url), isNull, reason: url);
    }
  });

  test('fictional fixtures use a general dish-and-area Maps search', () {
    const sample = Place(
      id: 'sample',
      name: 'Fictional Café',
      area: 'Davao City',
      sample: true,
      menu: [MenuDish(name: 'Sisig')],
    );
    expect(
      placeMapsUrl(sample).queryParameters['query'],
      'sisig in Davao City, Philippines',
    );
  });

  test(
    'the sourced catalog covers eight areas and focuses on Davao City',
    () async {
      final catalog = await loadCatalog();
      expect(
        catalog.map((place) => place.id).toSet(),
        hasLength(catalog.length),
      );
      expect(
        catalog.map((place) => DiningArea.fromText(place.area)).toSet(),
        DiningArea.values.toSet(),
      );
      final davao = catalog.where(
        (place) => place.area == DiningArea.davaoCity.label,
      );
      expect(davao.length, greaterThan(catalog.length / 2));
      for (final place in catalog) {
        expect(place.area, DiningArea.fromText(place.area)!.label);
        expect(place.sample, false);
        expect(Uri.parse(place.menuSource!).scheme, 'https');
        expect(DateTime.tryParse(place.checkedOn!), isNotNull);
        expect(place.menu, isNotEmpty);
      }
    },
  );

  test('Davao City ramen finds multiple menu-sourced ramen shops', () async {
    final catalog = await loadCatalog();
    final results = searchPlaces(
      places: catalog,
      tags: [],
      visits: [],
      keyword: 'Ramen',
      area: DiningArea.davaoCity,
    );

    expect(results.length, greaterThanOrEqualTo(10));
    expect(
      results.map((hit) => hit.place.name).toSet().length,
      greaterThanOrEqualTo(7),
    );
    expect(
      results.map((hit) => hit.place.id).toSet(),
      hasLength(results.length),
    );
    expect(
      results.map((hit) => hit.place.id),
      containsAll([
        'davao-nonki-autoville',
        'davao-shichiryu-obrero',
        'davao-sunahama-mabini',
      ]),
    );
    for (final hit in results) {
      expect(hit.place.area, DiningArea.davaoCity.label);
      expect(hit.firstDish?.source, DishSource.menu);
    }
  });

  test(
    'the catalog covers pares and other common cravings across multiple areas',
    () async {
      final catalog = await loadCatalog();
      List<PlaceMatch> search(String keyword, DiningArea area) => searchPlaces(
        places: catalog,
        tags: [],
        visits: [],
        keyword: keyword,
        area: area,
      );

      final pares = search('pares', DiningArea.davaoCity);
      expect(pares.length, greaterThanOrEqualTo(4));
      expect(pares.map((hit) => hit.place.id).toSet(), hasLength(pares.length));
      for (final (keyword, area) in [
        ('pares', DiningArea.davaoCity),
        ('silogs', DiningArea.davaoCity),
        ('pansit', DiningArea.davaoCity),
        ('milktea', DiningArea.davaoCity),
        ('bulalo', DiningArea.tagum),
        ('pizza', DiningArea.tagum),
        ('coffee', DiningArea.maco),
        ('pares', DiningArea.pantukan),
        ('burger', DiningArea.pantukan),
        ('pizza', DiningArea.digos),
        ('bar-b-q', DiningArea.digos),
        ('pares', DiningArea.digos),
      ]) {
        final hits = search(keyword, area);
        expect(hits, isNotEmpty, reason: '$keyword in ${area.label}');
        for (final hit in hits) {
          expect(hit.place.area, area.label);
          expect(hit.approximate, false);
          expect(hit.firstDish?.source, DishSource.menu);
        }
      }
    },
  );
}
