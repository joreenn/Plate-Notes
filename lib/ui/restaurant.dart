import 'package:flutter/material.dart';

import '../maps.dart';
import '../models.dart';
import '../plate_state.dart';
import '../search.dart';
import 'common.dart';
import 'theme.dart';
import 'visit.dart';

void showRestaurant(
  BuildContext context,
  PlateState state,
  Place place, {
  List<DishMatch> matches = const [],
}) {
  Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) =>
          _RestaurantPage(state: state, place: place, matches: matches),
    ),
  );
}

class _RestaurantPage extends StatelessWidget {
  const _RestaurantPage({
    required this.state,
    required this.place,
    required this.matches,
  });

  final PlateState state;
  final Place place;
  final List<DishMatch> matches;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) {
      final saved = state.isBookmarked(place.id);
      final dishes = <String, DishMatch>{
        for (final match in [...matches, ...state.dishesFor(place)])
          normalizeKeyword(match.dish.name): match,
      }.values;
      final visits = state.visitsAt(place.id);
      final source = Uri.tryParse(place.menuSource ?? '');
      final checked = DateTime.tryParse(place.checkedOn ?? '');
      return Scaffold(
        appBar: routeBar(context, 'Restaurant'),
        body: PageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(place.name, description: place.location),
              if (place.address.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.place_outlined,
                      size: 19,
                      color: InkColors.rust,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        place.address,
                        style: const TextStyle(color: InkColors.muted),
                      ),
                    ),
                  ],
                ),
              ],
              if (place.sample)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Evidence(DishSource.sample),
                  ),
                ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () =>
                        showVisitForm(context, state, place: place),
                    icon: const Icon(Icons.edit_note_rounded),
                    label: const Text('Log a Visit'),
                  ),
                  OutlinedButton.icon(
                    onPressed: state.isSavingBookmark(place.id)
                        ? null
                        : () => toggleBookmark(context, state, place),
                    icon: Icon(
                      saved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                    ),
                    label: Text(saved ? 'Saved to Want to Try' : 'Want to Try'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => openLink(
                      context,
                      placeMapsUrl(place, dish: matches.firstOrNull?.dish.name),
                      'Google Maps',
                    ),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: Text(
                      place.sample
                          ? 'Search Google Maps'
                          : 'Read Google reviews',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              PaperCard(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text('Dishes', style: editorial(33)),
                      ),
                      if (dishes.isEmpty) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Price unavailable',
                          style: TextStyle(color: InkColors.muted),
                        ),
                      ],
                      for (final match in dishes) ...[
                        const Divider(height: 20),
                        Wrap(
                          spacing: 10,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              match.dish.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            Evidence(match.source),
                            Text(
                              match.dish.price ?? 'Price unavailable',
                              style: const TextStyle(color: InkColors.muted),
                            ),
                          ],
                        ),
                      ],
                      if (source != null && source.scheme == 'https') ...[
                        const SizedBox(height: 9),
                        TextButton.icon(
                          onPressed: () =>
                              openLink(context, source, 'the menu source'),
                          icon: const Icon(Icons.open_in_new_rounded, size: 16),
                          label: const Text('View menu source'),
                        ),
                        if (checked != null)
                          Text(
                            'Menu checked ${formatDay(checked)}. Prices may change.',
                            style: const TextStyle(
                              color: InkColors.muted,
                              fontSize: 13,
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              if (visits.isNotEmpty) ...[
                const SizedBox(height: 22),
                Semantics(
                  header: true,
                  child: Text('Your visits', style: editorial(35)),
                ),
                const SizedBox(height: 10),
                for (final visit in visits)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: VisitCard(
                      key: ValueKey(visit.id),
                      state: state,
                      visit: visit,
                    ),
                  ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
