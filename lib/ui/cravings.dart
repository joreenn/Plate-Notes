import 'package:flutter/material.dart';

import '../maps.dart';
import '../models.dart';
import '../plate_state.dart';
import '../search.dart';
import 'add_place.dart';
import 'common.dart';
import 'restaurant.dart';
import 'theme.dart';

class CravingsPage extends StatefulWidget {
  const CravingsPage({super.key, required this.state});

  final PlateState state;

  @override
  State<CravingsPage> createState() => _CravingsPageState();
}

class _CravingsPageState extends State<CravingsPage> {
  final _dish = TextEditingController();
  int? _budget;

  @override
  void dispose() {
    _dish.dispose();
    super.dispose();
  }

  void _suggest(String dish) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _dish.text = dish);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.state,
    builder: (context, _) {
      final state = widget.state;
      final dish = tidy(_dish.text);
      final area = state.area;
      final places = state.cravings(dish, _budget);
      final mapsSearch = dish.isEmpty
          ? null
          : FilledButton.icon(
              onPressed: () =>
                  openLink(context, dishMapsUrl(dish, area), 'Google Maps'),
              icon: const Icon(Icons.map_outlined, size: 19),
              label: const Text('Search Google Maps'),
            );
      return PageBody(
        maxWidth: 1120,
        scrollKey: const PageStorageKey('cravings'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CravingPanel(
              dish: _dish,
              area: area,
              onDishChanged: (_) => setState(() {}),
              onAreaChanged: state.setArea,
              onSuggested: _suggest,
            ),
            if (state.areaSaveFailed)
              Row(
                children: [
                  const Expanded(
                    child: InlineError(
                      'Couldn’t save your area on this device.',
                    ),
                  ),
                  TextButton(
                    onPressed: () => state.setArea(area),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            const SizedBox(height: 28),
            _ResultsBar(
              dish: dish,
              area: area,
              count: places.length,
              approximate: places.firstOrNull?.approximate ?? false,
              mapsSearch: places.isEmpty ? null : mapsSearch,
              budget: _budget,
              onBudget: (budget) => setState(() => _budget = budget),
            ),
            const SizedBox(height: 14),
            if (places.isEmpty)
              EmptyNote(
                icon: Icons.search_off_rounded,
                title: _budget == null
                    ? 'No local matches'
                    : 'No places in this budget',
                message: _budget != null
                    ? 'Clear the budget to include dishes with higher or unknown prices.'
                    : dish.isEmpty
                    ? 'Enter a dish or choose another area.'
                    : 'Search Google Maps in ${area.label}, or add a place and dish tag to find it here next time.',
                action: mapsSearch == null && _budget == null
                    ? null
                    : Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (mapsSearch != null) ...[
                            mapsSearch,
                            OutlinedButton.icon(
                              onPressed: () => showAddPlace(
                                context,
                                state,
                                initialDish: cravingPhrase(dish, area),
                                parentTitle: 'Cravings',
                              ),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Add a Place'),
                            ),
                          ],
                          if (_budget != null)
                            TextButton(
                              onPressed: () => setState(() => _budget = null),
                              child: const Text('Clear budget filter'),
                            ),
                        ],
                      ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 750 ? 2 : 1;
                  const gap = 12.0;
                  final width =
                      (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final hit in places)
                        SizedBox(
                          width: width,
                          child: _ResultCard(hit: hit, state: state),
                        ),
                    ],
                  );
                },
              ),
          ],
        ),
      );
    },
  );
}

class _CravingPanel extends StatelessWidget {
  const _CravingPanel({
    required this.dish,
    required this.area,
    required this.onDishChanged,
    required this.onAreaChanged,
    required this.onSuggested,
  });

  final TextEditingController dish;
  final DiningArea area;
  final ValueChanged<String> onDishChanged;
  final ValueChanged<DiningArea> onAreaChanged;
  final ValueChanged<String> onSuggested;

  static const _suggestions = [
    'Sisig',
    'Lechon',
    'Ramen',
    'Grilled tuna panga',
    'Kinilaw',
    'Sinuglaw',
    'Chicken pastil',
    'Durian ice cream',
    'Pomelo',
    'Seafood',
    'Barbecue',
  ];

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: InkColors.hero,
      borderRadius: BorderRadius.circular(23),
      border: Border.all(color: InkColors.line),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(23),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 850;
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final title = Semantics(
            header: true,
            child: Text(
              'What are you craving?',
              style: editorial(wide ? 65 : 45),
            ),
          );
          final fields = LayoutBuilder(
            builder: (context, fieldSize) {
              final dishField = TextField(
                controller: dish,
                onChanged: onDishChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: 'Dish or restaurant',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: dish.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear dish search',
                          icon: const Icon(Icons.close_rounded, size: 19),
                          onPressed: () {
                            dish.clear();
                            onDishChanged('');
                          },
                        ),
                ),
              );
              final areaField = AreaField(area: area, onChanged: onAreaChanged);
              if (fieldSize.maxWidth < 460 || scale > 1.3) {
                return Column(
                  children: [dishField, const SizedBox(height: 10), areaField],
                );
              }
              return Row(
                children: [
                  Expanded(flex: 6, child: dishField),
                  const SizedBox(width: 10),
                  Expanded(flex: 4, child: areaField),
                ],
              );
            },
          );
          final content = Padding(
            padding: EdgeInsets.fromLTRB(
              wide ? 36 : 18,
              wide ? 30 : 19,
              wide ? 32 : 18,
              wide ? 26 : 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!wide && constraints.maxWidth >= 330 && scale <= 1.25)
                  Row(
                    children: [
                      Expanded(child: title),
                      const SizedBox(width: 12),
                      const SizedBox(
                        width: 84,
                        height: 84,
                        child: ClipRRect(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                          child: _FoodImage(),
                        ),
                      ),
                    ],
                  )
                else
                  title,
                SizedBox(height: wide ? 22 : 16),
                fields,
                const SizedBox(height: 9),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(right: 2),
                      child: Text(
                        'Try',
                        style: TextStyle(
                          color: InkColors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    for (final suggestion in _suggestions)
                      ChoiceChip(
                        label: Text(suggestion),
                        selected:
                            normalizeKeyword(dish.text) ==
                            suggestion.toLowerCase(),
                        showCheckmark: false,
                        onSelected: (_) => onSuggested(suggestion),
                      ),
                  ],
                ),
              ],
            ),
          );
          if (!wide) return content;
          final contentWidth = constraints.maxWidth * .58;
          return SizedBox(
            width: constraints.maxWidth,
            child: Stack(
              children: [
                SizedBox(width: contentWidth, child: content),
                Positioned(
                  left: contentWidth,
                  top: 0,
                  right: 0,
                  bottom: 0,
                  child: const _FoodImage(),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class _FoodImage extends StatelessWidget {
  const _FoodImage();

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/sisig.jpg',
    fit: BoxFit.cover,
    alignment: const Alignment(.2, .14),
    excludeFromSemantics: true,
  );
}

class _ResultsBar extends StatelessWidget {
  const _ResultsBar({
    required this.dish,
    required this.area,
    required this.count,
    required this.approximate,
    required this.mapsSearch,
    required this.budget,
    required this.onBudget,
  });

  static const _budgets = [0, 300, 500, 800, 1200];
  final String dish;
  final DiningArea area;
  final int count;
  final bool approximate;
  final Widget? mapsSearch;
  final int? budget;
  final ValueChanged<int?> onBudget;

  String _budgetLabel(int amount) =>
      amount == 0 ? 'Any budget' : 'Up to ${pesos(amount)}';

  @override
  Widget build(BuildContext context) {
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            dish.isEmpty
                ? 'Explore nearby'
                : '${approximate ? 'Close matches' : 'Matches'} for “$dish”',
            style: editorial(35),
          ),
        ),
        Text(
          dish.isEmpty
              ? '$count ${count == 1 ? 'place' : 'places'} in ${area.label}'
              : '$count ${count == 1 ? 'match' : 'matches'} in Plate Notes · ${area.label}',
          style: const TextStyle(color: InkColors.muted, fontSize: 14),
        ),
      ],
    );
    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        PopupMenuButton<int>(
          tooltip: 'Filter by budget',
          initialValue: budget ?? 0,
          onSelected: (amount) => onBudget(amount == 0 ? null : amount),
          itemBuilder: (context) => [
            for (final amount in _budgets)
              PopupMenuItem(value: amount, child: Text(_budgetLabel(amount))),
          ],
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 13),
            decoration: BoxDecoration(
              color: InkColors.sheet,
              border: Border.all(color: InkColors.line),
              borderRadius: BorderRadius.circular(12),
            ),
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.tune_rounded, size: 17, color: InkColors.rust),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    _budgetLabel(budget ?? 0),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
        ?mapsSearch,
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 720 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.3) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [heading, const SizedBox(height: 12), actions],
          );
        }
        return Row(
          children: [
            Expanded(child: heading),
            const SizedBox(width: 16),
            actions,
          ],
        );
      },
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.hit, required this.state});

  final PlaceMatch hit;
  final PlateState state;

  @override
  Widget build(BuildContext context) {
    final place = hit.place;
    final match = hit.firstDish;
    final dish = normalizeKeyword(match?.dish.name ?? '');
    final icon = switch (dish) {
      final name when name.contains('ramen') => Icons.ramen_dining_rounded,
      final name when name.contains('sisig') || name.contains('lechon') =>
        Icons.local_fire_department_outlined,
      _ => Icons.restaurant_outlined,
    };
    final saved = state.isBookmarked(place.id);
    return PaperCard(
      onTap: () => showRestaurant(context, state, place, matches: hit.dishes),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: PlaceHeading(place, icon: icon)),
                IconButton(
                  tooltip: saved
                      ? 'Remove ${place.branchName} from Want to Try'
                      : 'Save ${place.branchName} to Want to Try',
                  icon: Icon(
                    saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: InkColors.rust,
                  ),
                  onPressed: state.isSavingBookmark(place.id)
                      ? null
                      : () => toggleBookmark(context, state, place),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (match != null)
                  Text(
                    match.dish.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                if (match != null) Evidence(match.source),
                Text(
                  match?.dish.price ?? 'Price unavailable',
                  style: const TextStyle(color: InkColors.muted, fontSize: 13),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
