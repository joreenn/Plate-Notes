import 'package:flutter/foundation.dart';

import 'models.dart';
import 'repository.dart';
import 'search.dart';

class PlateState extends ChangeNotifier {
  PlateState(this._repository, Iterable<Place> catalog, LibrarySnapshot library)
    : _catalog = {for (final place in catalog) place.id: place},
      _localPlaces = library.localPlaces,
      _bookmarks = library.bookmarks,
      _tags = library.tags,
      _visits = library.visits,
      area = library.area;

  final PlateRepository _repository;
  final Map<String, Place> _catalog;
  final Map<String, Place> _localPlaces;
  final Set<String> _bookmarks;
  final List<DishTag> _tags;
  final Map<String, Visit> _visits;
  final _savingBookmarks = <String>{};
  var _areaWrite = Future<void>.value();
  int _areaVersion = 0;
  DiningArea area;
  bool areaSaveFailed = false;

  Map<String, Place> get places {
    final referenced = {
      ..._bookmarks,
      ..._visits.values.map((visit) => visit.placeId),
    };
    return {
      for (final place in _localPlaces.values)
        if (place.id.startsWith('local-') || referenced.contains(place.id))
          place.id: place,
      ..._catalog,
    };
  }

  bool isBookmarked(String id) => _bookmarks.contains(id);

  bool isSavingBookmark(String id) => _savingBookmarks.contains(id);

  List<Place> get bookmarkedPlaces =>
      ([for (final id in _bookmarks) ?places[id]]..sort(comparePlaces));

  List<DishTag> tagsFor(String id) => [
    for (final tag in _tags)
      if (tag.placeId == id) tag,
  ];

  Visit? visit(String id) => _visits[id];

  List<Visit> visitsAt(String id) => searchVisits(
    visits: _visits.values.where((visit) => visit.placeId == id),
    places: places,
    keyword: '',
  );

  List<Visit> journal(String keyword, {required bool orderAgain}) =>
      searchVisits(
        visits: _visits.values,
        places: places,
        keyword: keyword,
        orderAgain: orderAgain,
      );

  List<PlaceMatch> cravings(String keyword, int? budget) => searchPlaces(
    places: places.values,
    tags: _tags,
    visits: _visits.values,
    keyword: keyword,
    area: area,
    budget: budget,
  );

  List<DishMatch> dishesFor(Place place) =>
      placeDishes(place, _tags, _visits.values);

  void setArea(DiningArea value) {
    area = value;
    final version = ++_areaVersion;
    areaSaveFailed = false;
    notifyListeners();
    _areaWrite = _areaWrite.then((_) async {
      if (version != _areaVersion) return;
      try {
        await _repository.setArea(value);
      } catch (_) {
        if (version == _areaVersion) {
          areaSaveFailed = true;
          notifyListeners();
        }
      }
    });
  }

  Future<void> toggleBookmark(Place place) async {
    final id = place.id;
    if (!_savingBookmarks.add(id)) return;
    final wasSaved = _bookmarks.remove(id);
    if (!wasSaved) _bookmarks.add(id);
    _localPlaces[id] = place;
    notifyListeners();
    try {
      await _repository.setBookmark(place, !wasSaved);
    } catch (_) {
      if (wasSaved) {
        _bookmarks.add(id);
      } else {
        _bookmarks.remove(id);
      }
      rethrow;
    } finally {
      _savingBookmarks.remove(id);
      notifyListeners();
    }
  }

  bool hasPlace(Place place) => places.values.any(
    (known) =>
        normalizeKeyword(known.branchName) ==
            normalizeKeyword(place.branchName) &&
        DiningArea.fromText(known.area) == DiningArea.fromText(place.area),
  );

  Future<void> addPlace(
    Place place,
    DishTag? tag, {
    required bool bookmark,
  }) async {
    await _repository.addPlace(place, tag, bookmark: bookmark);
    _localPlaces[place.id] = place;
    if (tag != null) _tags.add(tag);
    if (bookmark) _bookmarks.add(place.id);
    notifyListeners();
  }

  Future<void> saveVisit(
    Place place,
    Visit visit, {
    required PhotoChange photoChange,
    Uint8List? photoBytes,
  }) async {
    final saved = await _repository.saveVisit(
      place,
      visit,
      photoChange: photoChange,
      photoBytes: photoBytes,
    );
    _localPlaces[place.id] = place;
    _visits[saved.id] = saved;
    notifyListeners();
  }

  Future<void> deleteVisit(String id) async {
    await _repository.deleteVisit(id);
    _visits.remove(id);
    notifyListeners();
  }

  Future<Uint8List?> readPhoto(String id) => _repository.readPhoto(id);
}
