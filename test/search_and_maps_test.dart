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
        area: '  mAkAtI ',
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
      expect(standard.first.firstDish!.dish.name, 'Lechon');
    },
  );

  test(
    'exact dishes rank ahead of partials and equal hits are alphabetical',
    () {
      const places = [
        Place(
          id: '1',
          name: 'Alden',
          area: 'Makati',
          menu: [MenuDish(name: 'Sisig with rice')],
        ),
        Place(
          id: '2',
          name: 'Cora',
          area: 'Makati',
          menu: [MenuDish(name: 'Sisig', minimum: 280)],
        ),
        Place(
          id: '3',
          name: 'Belen',
          area: 'Makati',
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
        area: 'Makati',
        budget: budget,
      );
      expect(search('sisig').map((hit) => hit.place.id), ['3', '2', '1']);
      expect(search('sisi').map((hit) => hit.place.id), ['1', '3', '2']);
      expect(search('sisig', 300).map((hit) => hit.place.id), ['2']);
      expect(search('Belen').single.place.id, '3');
    },
  );

  test('personal evidence is searchable alongside menu evidence', () {
    const place = Place(
      id: 'one',
      name: 'Test Cafe',
      neighborhood: 'Poblacion',
      area: 'Makati',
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
    List<PlaceMatch> search(String keyword, String area) => searchPlaces(
      places: [place],
      tags: [tag],
      visits: [visit],
      keyword: keyword,
      area: area,
    );
    expect(
      search('chashu', 'Poblacion, Makati').single.firstDish!.source,
      DishSource.tag,
    );
    expect(
      search('miso', 'Makati City').single.firstDish!.source,
      DishSource.journal,
    );
    expect(search('miso', 'Pasay'), isEmpty);
  });

  test('Google Maps URLs encode the dish, branch, and area', () {
    expect(
      dishMapsUrl('SISIG', ' Makati ').toString(),
      'https://www.google.com/maps/search/?api=1&query=sisig%20in%20Makati',
    );
    final url = dishMapsUrl('  Ramen &  Gyoza ', 'Forbes Park / Dasmariñas');
    expect(url.queryParameters, {
      'api': '1',
      'query': 'ramen & gyoza in Forbes Park / Dasmariñas',
    });
    expect(url.toString(), contains('ramen%20%26%20gyoza'));
    final branch = placeMapsUrl(
      const Place(
        id: '1',
        name: 'Noodles & Co.',
        branch: 'Greenbelt 5',
        area: 'Makati',
      ),
    );
    expect(
      branch.queryParameters['query'],
      'Noodles & Co. Greenbelt 5 in Makati',
    );
  });

  test('validates secure Google Maps share links', () {
    const share = 'https://maps.app.goo.gl/Example1';
    const full = 'https://www.google.com/maps/place/A+Cafe/';
    expect(validatedMapsLink(' $share '), Uri.parse(share));
    expect(validatedMapsLink(full), Uri.parse(full));
    expect(validatedMapsLink('https://maps.google.com/?q=Makati'), isNotNull);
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
      area: 'Makati',
      sample: true,
      menu: [MenuDish(name: 'Sisig')],
    );
    expect(placeMapsUrl(sample).queryParameters['query'], 'sisig in Makati');
  });

  test('starter catalog has distinct IDs and checked menu sources', () async {
    final catalog = await loadCatalog();
    expect(catalog, isNotEmpty);
    expect(catalog.map((place) => place.id).toSet(), hasLength(catalog.length));
    for (final place in catalog) {
      expect(place.id, startsWith('makati-'));
      expect(place.area, 'Makati');
      expect(place.sample, false);
      expect(Uri.parse(place.menuSource!).scheme, 'https');
      expect(DateTime.tryParse(place.checkedOn!), isNotNull);
      expect(place.menu, isNotEmpty);
    }
  });
}
