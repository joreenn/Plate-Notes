import 'models.dart';

String normalizeKeyword(String text) =>
    tidy(text.toLowerCase()).replaceAll(RegExp(r'\bletchon\b'), 'lechon');

bool _matches(String query, String candidate) =>
    query.split(' ').every(candidate.contains);

bool _matchesArea(String query, Place place) => _matches(
  query,
  normalizeKeyword('${place.area} ${place.neighborhood} ${place.branch}'),
);

enum DishSource {
  menu('On the menu'),
  journal('From your journal'),
  tag('Your dish tag'),
  sample('Sample data');

  const DishSource(this.label);
  final String label;
}

class DishMatch {
  const DishMatch(this.dish, this.source);

  final MenuDish dish;
  final DishSource source;
}

class PlaceMatch {
  const PlaceMatch(this.place, this.dishes, this.rank);

  final Place place;
  final List<DishMatch> dishes;
  final int rank;

  DishMatch? get firstDish => dishes.firstOrNull;
}

List<DishMatch> placeDishes(
  Place place,
  Iterable<DishTag> tags,
  Iterable<Visit> visits,
) {
  final dishes = <String, DishMatch>{};
  void add(MenuDish dish, DishSource source) {
    dishes.putIfAbsent(
      normalizeKeyword(dish.name),
      () => DishMatch(dish, source),
    );
  }

  for (final dish in place.menu) {
    add(dish, place.sample ? DishSource.sample : DishSource.menu);
  }
  for (final tag in tags.where((tag) => tag.placeId == place.id)) {
    add(MenuDish(name: tag.name), DishSource.tag);
  }
  for (final visit in visits.where((visit) => visit.placeId == place.id)) {
    for (final dish in visit.dishes) {
      add(MenuDish(name: dish.name), DishSource.journal);
    }
  }
  return dishes.values.toList(growable: false);
}

int? _dishRank(String query, MenuDish dish) {
  final name = normalizeKeyword(dish.name);
  final tags = dish.tags.map(normalizeKeyword);
  if (query == name) return 0;
  if (tags.contains(query)) return 1;
  if (_matches(query, name) || tags.any((tag) => _matches(query, tag))) {
    return 2;
  }
  return null;
}

int comparePlaces(Place a, Place b) {
  final names = normalizeKeyword(a.name).compareTo(normalizeKeyword(b.name));
  if (names != 0) return names;
  final branches = normalizeKeyword(a.branch)
      .compareTo(normalizeKeyword(b.branch));
  return branches != 0 ? branches : a.id.compareTo(b.id);
}

List<PlaceMatch> searchPlaces({
  required Iterable<Place> places,
  required Iterable<DishTag> tags,
  required Iterable<Visit> visits,
  required String keyword,
  required String area,
  int? budget,
}) {
  final locationQuery = normalizeKeyword(area.replaceAll(',', ' '))
      .replaceFirst(RegExp(r' city$'), '');
  if (locationQuery.isEmpty) return const [];
  final query = normalizeKeyword(keyword);
  final results = <PlaceMatch>[];
  for (final place in places) {
    if (!_matchesArea(locationQuery, place)) continue;
    final dishes = placeDishes(place, tags, visits);
    final eligible = budget == null
        ? dishes
        : dishes
              .where((match) => (match.dish.minimum ?? budget + 1) <= budget)
              .toList();
    if (budget != null && eligible.isEmpty) continue;
    if (query.isEmpty) {
      results.add(PlaceMatch(place, eligible, 4));
      continue;
    }
    final ranked = <({DishMatch match, int rank})>[];
    for (final match in eligible) {
      final rank = _dishRank(query, match.dish);
      if (rank != null) ranked.add((match: match, rank: rank));
    }
    ranked.sort((a, b) {
      final ranks = a.rank.compareTo(b.rank);
      if (ranks != 0) return ranks;
      final sources = a.match.source.index.compareTo(b.match.source.index);
      return sources != 0
          ? sources
          : normalizeKeyword(a.match.dish.name)
                .compareTo(normalizeKeyword(b.match.dish.name));
    });
    if (ranked.isNotEmpty) {
      results.add(
        PlaceMatch(place, [
          for (final hit in ranked) hit.match,
        ], ranked.first.rank),
      );
    } else if (_matches(query, normalizeKeyword(place.branchName))) {
      results.add(PlaceMatch(place, eligible, 3));
    }
  }
  results.sort((a, b) {
    final rank = a.rank.compareTo(b.rank);
    return rank != 0 ? rank : comparePlaces(a.place, b.place);
  });
  return results;
}

List<Visit> searchVisits({
  required Iterable<Visit> visits,
  required Map<String, Place> places,
  required String keyword,
  bool orderAgain = false,
}) {
  final query = normalizeKeyword(keyword);
  final matches = visits.where((visit) {
    final dishes = visit.dishes.where((dish) => !orderAgain || dish.orderAgain);
    if (orderAgain && dishes.isEmpty) return false;
    return query.isEmpty ||
        _matches(
          query,
          normalizeKeyword(places[visit.placeId]?.branchName ?? ''),
        ) ||
        dishes.any((dish) => _matches(query, normalizeKeyword(dish.name)));
  }).toList();
  return matches..sort((a, b) {
    final days = b.day.compareTo(a.day);
    if (days != 0) return days;
    final times = b.createdAt.compareTo(a.createdAt);
    return times != 0 ? times : a.id.compareTo(b.id);
  });
}
