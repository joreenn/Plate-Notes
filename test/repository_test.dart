import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:plate_notes/models.dart';
import 'package:plate_notes/plate_state.dart';
import 'package:plate_notes/repository.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  test(
    'area preferences survive reopening and stay in their own profile',
    () async {
      final firstProfile = newDatabaseFactoryMemory();
      final secondProfile = newDatabaseFactoryMemory();
      final firstDatabase = await firstProfile.openDatabase('plate-notes.db');
      final first = PlateRepository(firstDatabase);
      final second = PlateRepository(
        await secondProfile.openDatabase('plate-notes.db'),
      );
      addTearDown(second.close);
      expect((await first.load()).area, DiningArea.davaoCity);
      expect((await second.load()).area, DiningArea.davaoCity);

      final preference = stringMapStoreFactory
          .store('preferences')
          .record('search');
      await preference.put(firstDatabase, {'area': 'Tagum'});
      expect((await first.load()).area, DiningArea.tagum);
      await preference.put(firstDatabase, {'area': 'Digos'});
      expect((await first.load()).area, DiningArea.digos);

      await first.setArea(DiningArea.carmen);
      await second.setArea(DiningArea.mabini);
      await first.close();
      final reopened = PlateRepository(
        await firstProfile.openDatabase('plate-notes.db'),
      );
      addTearDown(reopened.close);
      expect((await reopened.load()).area, DiningArea.carmen);
      expect((await second.load()).area, DiningArea.mabini);
    },
  );

  test('saves photo bytes and dishes independently of bookmarks', () async {
    final factory = newDatabaseFactoryMemory();
    var repo = PlateRepository(await factory.openDatabase('test-library'));
    const branch = Place(id: 'local-1', name: 'Test Café', area: 'Pantukan');
    const tag = DishTag(id: 'tag', placeId: 'local-1', name: 'Ramen');
    final day = DateTime(2026, 12, 12);
    const first = VisitDish(id: 'dish-1', name: 'Ramen', orderAgain: true);
    const second = VisitDish(id: 'dish-2', name: 'Gyoza', orderAgain: false);
    final original = Visit(
      id: 'visit',
      placeId: branch.id,
      day: day,
      createdAt: 1,
      dishes: [first, second],
      note: 'After work',
      photoVersion: 1,
    );
    final bytes = Uint8List.fromList([255, 12, 80, 0]);
    await repo.addPlace(branch, tag, bookmark: true);
    await repo.setArea(DiningArea.pantukan);
    await repo.saveVisit(
      branch,
      original,
      photoChange: PhotoChange.replace,
      photoBytes: bytes,
    );
    await repo.close();
    repo = PlateRepository(await factory.openDatabase('test-library'));
    addTearDown(repo.close);

    final snapshot = await repo.load();
    expect(snapshot.area, DiningArea.pantukan);
    expect(snapshot.bookmarks, {branch.id});
    expect(snapshot.tags.single.name, 'Ramen');
    expect(snapshot.visits['visit']!.dishes.map((dish) => dish.name), [
      'Ramen',
      'Gyoza',
    ]);
    expect(await repo.readPhoto('visit'), bytes);

    await repo.setBookmark(branch, false);
    final edited = Visit(
      id: original.id,
      placeId: branch.id,
      day: day,
      createdAt: original.createdAt,
      dishes: [first],
      note: 'Edited',
      spendCentavos: 45050,
    );
    await repo.saveVisit(branch, edited, photoChange: PhotoChange.keep);
    final current = await repo.load();
    expect(current.bookmarks, isEmpty);
    expect(current.visits['visit']!.dishes.single.orderAgain, true);
    expect(current.visits['visit']!.spendCentavos, 45050);
    expect(current.visits['visit']!.note, 'Edited');
    expect(await repo.readPhoto('visit'), bytes);

    await repo.deleteVisit('visit');
    expect((await repo.load()).visits, isEmpty);
    expect(await repo.readPhoto('visit'), isNull);
    expect((await repo.load()).localPlaces[branch.id]!.name, branch.name);
  });

  test('an old area preference falls back without losing bookmark, visit, or photo', () async {
    final factory = newDatabaseFactoryMemory();
    final database = await factory.openDatabase('old-library');
    final repo = PlateRepository(database);
    addTearDown(repo.close);
    await stringMapStoreFactory.store('preferences').record('search').put(
      database,
      {'area': 'Makati'},
    );
    const oldPlace = Place(
      id: 'makati-previous',
      name: 'Previously saved',
      area: 'Makati',
    );
    await repo.setBookmark(oldPlace, true);
    final image = Uint8List.fromList([42]);
    await repo.saveVisit(
      oldPlace,
      Visit(
        id: 'old-visit',
        placeId: oldPlace.id,
        day: DateTime(2026),
        createdAt: 1,
        dishes: const [VisitDish(id: 'dish', name: 'Sisig', orderAgain: false)],
        photoVersion: 1,
      ),
      photoChange: PhotoChange.replace,
      photoBytes: image,
    );
    final snapshot = await repo.load();
    final state = PlateState(repo, [], snapshot);
    addTearDown(state.dispose);

    expect(state.area, DiningArea.davaoCity);
    expect(state.cravings('sisig', null), isEmpty);
    expect(state.bookmarkedPlaces.single.id, oldPlace.id);
    expect(state.journal('', orderAgain: false).single.id, 'old-visit');
    expect(await state.readPhoto('old-visit'), image);
  });
}
