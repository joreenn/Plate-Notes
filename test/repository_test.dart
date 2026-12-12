import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:plate_notes/models.dart';
import 'package:plate_notes/repository.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  test('saves photo bytes and dishes independently of bookmarks', () async {
    final factory = newDatabaseFactoryMemory();
    var repo = PlateRepository(await factory.openDatabase('test-library'));
    const branch = Place(id: 'local-1', name: 'Test Café', area: 'Makati');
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
    await repo.setArea('Poblacion');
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
    expect(snapshot.area, 'Poblacion');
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
}
