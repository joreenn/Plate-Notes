import 'models.dart';

String normalizeKeyword(String text) =>
    tidy(text.toLowerCase()).replaceAll(RegExp(r'\bletchon\b'), 'lechon');

final _searchLeadIn = RegExp(
  r'^(?:where (?:to|can i) (?:eat|find|get|buy|order)|'
  r'looking for|(?:show|find) me|(?:restaurants?|places?) (?:serving|that serve)|best) ',
);
final _nearMe = RegExp(r' (?:near me|nearby)$');

String cravingPhrase(String text, DiningArea area) {
  final label = normalizeKeyword(area.label);
  final phrase = normalizeKeyword(text)
      .replaceFirst(RegExp(r'\?+$'), '')
      .replaceFirst(_searchLeadIn, '')
      .replaceFirst(_nearMe, '')
      .trim();
  for (final location in {
    normalizeKeyword(area.mapsLocation),
    normalizeKeyword(area.mapsLocation.replaceAll(',', '')),
    normalizeKeyword(area.mapsLocation.split(',').first),
    label,
    label.replaceFirst(RegExp(r' city$'), ''),
  }) {
    for (final preposition in [' in ', ' near ', ' around ', ' ']) {
      final suffix = '$preposition$location';
      if (phrase.endsWith(suffix)) {
        return phrase
            .substring(0, phrase.length - suffix.length)
            .replaceFirst(_nearMe, '');
      }
    }
    final prefix = '$location ';
    if (phrase.startsWith(prefix)) return phrase.substring(prefix.length);
  }
  return phrase;
}

const _accentGroups = [
  'aàáâãäå',
  'eèéêë',
  'iìíîï',
  'oòóôõöø',
  'uùúûü',
  'cç',
  'nñ',
  'yýÿ',
];
final _baseLetters = {
  for (final group in _accentGroups)
    for (final letter in group.substring(1).split('')) letter: group[0],
};
final _accentLetters = RegExp('[${_baseLetters.keys.join()}]');
final _marks = RegExp(r'\p{M}+', unicode: true);
final _apostrophes = RegExp("['’‘]");
final _wordBreak = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

const _spellings = {
  'bar b q': 'barbecue',
  'barbeque': 'barbecue',
  'bbq': 'barbecue',
  'burgers': 'burger',
  'doughnuts': 'donut',
  'doughnut': 'donut',
  'donuts': 'donut',
  'halo halo': 'halohalo',
  'kare kare': 'karekare',
  'litson': 'lechon',
  'lumpiang': 'lumpia',
  'milk tea': 'milktea',
  'pansit': 'pancit',
  'pakbet': 'pinakbet',
  'pizzas': 'pizza',
  'silogs': 'silog',
};
final _spellingPattern = RegExp(r'\b(?:' + _spellings.keys.join('|') + r')\b');

String _searchText(String value) => tidy(
  normalizeKeyword(value)
      .replaceAllMapped(_accentLetters, (match) => _baseLetters[match[0]]!)
      .replaceAll(_marks, '')
      .replaceAll(_apostrophes, '')
      .replaceAll('&', ' and ')
      .replaceAll(_wordBreak, ' '),
).replaceAllMapped(_spellingPattern, (match) => _spellings[match[0]]!);

List<String> _queryTerms(String query) => [
  for (final word in query.split(' ').toSet())
    if (!const {'', 'and', 'at', 'with', 'sa', 'ng'}.contains(word)) word,
];

bool _matches(List<String> terms, String candidate) =>
    terms.every(candidate.contains);

bool _isSingleTypo(String first, String second) {
  if (first.length < 4 ||
      second.length < 4 ||
      (first.length - second.length).abs() > 1) {
    return false;
  }
  final (shorter, longer) = first.length <= second.length
      ? (first, second)
      : (second, first);
  var offset = 0;
  while (offset < shorter.length && shorter[offset] == longer[offset]) {
    offset++;
  }
  final next = offset + 1;
  if (shorter.length != longer.length) {
    return shorter.substring(offset) == longer.substring(next);
  }
  if (offset == shorter.length) return false;
  if (shorter.substring(next) == longer.substring(next)) return true;
  return next < shorter.length &&
      shorter[offset] == longer[next] &&
      shorter[next] == longer[offset] &&
      shorter.substring(next + 1) == longer.substring(next + 1);
}

bool _matchesWithTypo(List<String> terms, String candidate) {
  final missing = terms.where((term) => !candidate.contains(term)).toList();
  return missing.length == 1 &&
      candidate.split(' ').any((word) => _isSingleTypo(missing.single, word));
}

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
  const PlaceMatch(
    this.place,
    this.dishes,
    this.rank, {
    this.approximate = false,
  });

  final Place place;
  final List<DishMatch> dishes;
  final int rank;
  final bool approximate;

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
  required DiningArea area,
  int? budget,
}) {
  final browsing = tidy(keyword).isEmpty;
  final query = _searchText(cravingPhrase(keyword, area));
  final terms = _queryTerms(query);
  if (!browsing && terms.isEmpty) return [];
  final candidates = [
    for (final place in places)
      if (DiningArea.fromText(place.area) == area)
        (place: place, dishes: placeDishes(place, tags, visits)),
  ];

  List<PlaceMatch> find({required bool approximate, int? limit}) {
    final matches = approximate ? _matchesWithTypo : _matches;
    final results = <PlaceMatch>[];
    for (final (:place, :dishes) in candidates) {
      final eligible = limit == null
          ? dishes
          : dishes
                .where((match) => (match.dish.minimum ?? limit + 1) <= limit)
                .toList();
      if (limit != null && eligible.isEmpty) continue;
      if (browsing) {
        results.add(PlaceMatch(place, eligible, 4));
        continue;
      }
      final branch = _searchText(place.branchName);
      final branchMatches = matches(terms, branch);
      final ranked = <({DishMatch match, int rank})>[];
      for (final match in eligible) {
        final name = _searchText(match.dish.name);
        final tags = match.dish.tags.map(_searchText).toList();
        if (!approximate && query == name) {
          ranked.add((match: match, rank: 0));
        } else if (!approximate && tags.contains(query)) {
          ranked.add((match: match, rank: 1));
        } else {
          final dish = [name, ...tags].join(' ');
          if (matches(terms, dish) ||
              (!branchMatches && matches(terms, '$dish $branch'))) {
            ranked.add((match: match, rank: 2));
          }
        }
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
          PlaceMatch(
            place,
            [for (final hit in ranked) hit.match],
            ranked.first.rank,
            approximate: approximate,
          ),
        );
      } else if (branchMatches) {
        results.add(PlaceMatch(place, eligible, 3, approximate: approximate));
      }
    }
    return results..sort((a, b) {
      final rank = a.rank.compareTo(b.rank);
      return rank != 0 ? rank : comparePlaces(a.place, b.place);
    });
  }

  final direct = find(approximate: false, limit: budget);
  if (browsing || direct.isNotEmpty || terms.every((term) => term.length < 4)) {
    return direct;
  }
  // An active budget must not replace a known dish with a similar spelling.
  if (budget != null && find(approximate: false).isNotEmpty) return direct;
  return find(approximate: true, limit: budget);
}

List<Visit> searchVisits({
  required Iterable<Visit> visits,
  required Map<String, Place> places,
  required String keyword,
  bool orderAgain = false,
}) {
  final query = _searchText(keyword);
  final terms = _queryTerms(query);
  final matches = visits.where((visit) {
    final dishes = visit.dishes.where((dish) => !orderAgain || dish.orderAgain);
    if (orderAgain && dishes.isEmpty) return false;
    if (tidy(keyword).isEmpty) return true;
    return terms.isNotEmpty &&
        (_matches(
              terms,
              _searchText(places[visit.placeId]?.branchName ?? ''),
            ) ||
            dishes.any((dish) => _matches(terms, _searchText(dish.name))));
  }).toList();
  return matches..sort((a, b) {
    final days = b.day.compareTo(a.day);
    if (days != 0) return days;
    final times = b.createdAt.compareTo(a.createdAt);
    return times != 0 ? times : a.id.compareTo(b.id);
  });
}
