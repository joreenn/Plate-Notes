import 'package:flutter_test/flutter_test.dart';
import 'package:plate_notes/maps.dart';
import 'package:plate_notes/models.dart';
import 'package:plate_notes/repository.dart';
import 'package:plate_notes/search.dart';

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
      area: 'Digos',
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

  test(
    'Google Maps URLs encode keywords and qualify similarly named areas',
    () {
      expect(
        dishMapsUrl('SISIG', DiningArea.davaoCity).toString(),
        'https://www.google.com/maps/search/?api=1&query=sisig%20in%20Davao%20City',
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
    },
  );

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
      'sisig in Davao City',
    );
  });

  test('starter catalog covers only the five supported areas with distinct sourced branches', () async {
    final catalog = await loadCatalog();
    expect(catalog.map((place) => place.id).toSet(), hasLength(catalog.length));
    expect(
      catalog.map((place) => DiningArea.fromText(place.area)).toSet(),
      DiningArea.values.toSet(),
    );
    for (final place in catalog) {
      expect(place.area, DiningArea.fromText(place.area)!.label);
      expect(place.sample, false);
      expect(Uri.parse(place.menuSource!).scheme, 'https');
      expect(DateTime.tryParse(place.checkedOn!), isNotNull);
      expect(place.menu, isNotEmpty);
    }
  });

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
}
