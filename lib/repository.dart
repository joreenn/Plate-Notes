import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:sembast/blob.dart';
import 'package:sembast/sembast.dart';
import 'package:sembast_web/sembast_web.dart' show databaseFactoryWeb;

import 'models.dart';

final _places = stringMapStoreFactory.store('places');
final _bookmarks = stringMapStoreFactory.store('bookmarks');
final _tags = stringMapStoreFactory.store('dish_tags');
final _visits = stringMapStoreFactory.store('visits');
final _dishes = stringMapStoreFactory.store('visit_dishes');
final _photos = stringMapStoreFactory.store('photos');
final _preferences = stringMapStoreFactory.store('preferences');

enum PhotoChange { keep, replace, remove }

class LibrarySnapshot {
  const LibrarySnapshot({
    required this.localPlaces,
    required this.bookmarks,
    required this.tags,
    required this.visits,
    required this.area,
  });

  final Map<String, Place> localPlaces;
  final Set<String> bookmarks;
  final List<DishTag> tags;
  final Map<String, Visit> visits;
  final DiningArea area;
}

Future<List<Place>> loadCatalog() async {
  final raw = await rootBundle.loadString('assets/data/restaurants.json');
  final data = jsonDecode(raw) as Map<String, dynamic>;
  return (data['restaurants'] as List)
      .map((place) => Place.fromJson(place as Map<String, dynamic>))
      .toList(growable: false);
}

class PlateRepository {
  PlateRepository(this._database);

  final Database _database;

  static Future<PlateRepository> open() async {
    final database = await databaseFactoryWeb.openDatabase('plate-notes.db');
    return PlateRepository(database);
  }

  Future<LibrarySnapshot> load() => _database.transaction((transaction) async {
    final places = await _places.find(transaction);
    final bookmarks = await _bookmarks.find(transaction);
    final tags = await _tags.find(transaction);
    final visits = await _visits.find(transaction);
    final dishes = await _dishes.find(
      transaction,
      finder: Finder(sortOrders: [SortOrder('position')]),
    );
    final preferences = await _preferences.record('search').get(transaction);
    final dishesByVisit = <String, List<VisitDish>>{};
    for (final dish in dishes) {
      final list = dishesByVisit.putIfAbsent(
        dish['visitId'] as String,
        () => [],
      );
      list.add(
        VisitDish(
          id: dish.key,
          name: dish['name'] as String,
          orderAgain: dish['orderAgain'] as bool? ?? false,
        ),
      );
    }
    return LibrarySnapshot(
      localPlaces: {
        for (final row in places) row.key: Place.fromJson(row.value),
      },
      bookmarks: {for (final row in bookmarks) row.key},
      tags: [for (final row in tags) DishTag.fromJson(row.key, row.value)],
      visits: {
        for (final row in visits)
          row.key: Visit.fromJson(
            row.key,
            row.value,
            dishesByVisit[row.key] ?? [],
          ),
      },
      area:
          DiningArea.fromText(preferences?['area'] as String?) ??
          DiningArea.defaultArea,
    );
  });

  Future<void> setArea(DiningArea area) async {
    await _preferences.record('search').put(_database, {'area': area.label});
  }

  Future<void> addPlace(Place place, DishTag? tag, {required bool bookmark}) =>
      _database.transaction((transaction) async {
        await _places.record(place.id).put(transaction, place.toLocalRecord());
        if (tag != null) {
          await _tags.record(tag.id).put(transaction, tag.toJson());
        }
        if (bookmark) await _bookmarks.record(place.id).put(transaction, {});
      });

  Future<void> setBookmark(Place place, bool bookmark) => _database.transaction(
    (transaction) async {
      final record = _bookmarks.record(place.id);
      if (bookmark) {
        await _places.record(place.id).put(transaction, place.toLocalRecord());
        await record.put(transaction, {});
      } else {
        await record.delete(transaction);
      }
    },
  );

  Future<Uint8List?> readPhoto(String visitId) async {
    final record = await _photos.record(visitId).get(_database);
    final stored = record?['bytes'] as Blob?;
    return stored?.bytes;
  }

  Future<Visit> saveVisit(
    Place place,
    Visit visit, {
    required PhotoChange photoChange,
    Uint8List? photoBytes,
  }) {
    if (place.id != visit.placeId || visit.dishes.isEmpty) {
      throw ArgumentError('A visit needs a place and at least one dish.');
    }
    if (photoChange == PhotoChange.replace &&
        (photoBytes == null ||
            photoBytes.isEmpty ||
            visit.photoVersion == null)) {
      throw ArgumentError('The replacement photo has no bytes or version.');
    }
    return _database.transaction((transaction) async {
      final record = _visits.record(visit.id);
      final photo = _photos.record(visit.id);
      final previous = await record.get(transaction);
      final version = switch (photoChange) {
        PhotoChange.keep => previous?['photoVersion'] as int?,
        PhotoChange.replace => visit.photoVersion,
        PhotoChange.remove => null,
      };
      switch (photoChange) {
        case PhotoChange.keep:
          break;
        case PhotoChange.replace:
          await photo.put(transaction, {'bytes': Blob(photoBytes!)});
        case PhotoChange.remove:
          await photo.delete(transaction);
      }
      await _places.record(place.id).put(transaction, place.toLocalRecord());
      final visitData = visit.toJson(storedPhotoVersion: version);
      await record.put(transaction, visitData);
      await _dishes.delete(
        transaction,
        finder: Finder(filter: Filter.equals('visitId', visit.id)),
      );
      for (final (position, dish) in visit.dishes.indexed) {
        await _dishes
            .record(dish.id)
            .put(transaction, dish.toJson(visit.id, position));
      }
      return Visit.fromJson(visit.id, visitData, visit.dishes);
    });
  }

  Future<void> deleteVisit(String id) =>
      _database.transaction((transaction) async {
        await _dishes.delete(
          transaction,
          finder: Finder(filter: Filter.equals('visitId', id)),
        );
        await _photos.record(id).delete(transaction);
        await _visits.record(id).delete(transaction);
      });

  Future<void> close() => _database.close();
}
