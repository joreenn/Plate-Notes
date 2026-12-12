import 'package:flutter/material.dart';

import '../plate_state.dart';
import 'add_place.dart';
import 'common.dart';
import 'restaurant.dart';
import 'theme.dart';
import 'visit.dart';

class WantToTryPage extends StatelessWidget {
  const WantToTryPage({super.key, required this.state});

  final PlateState state;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) {
      final saved = state.bookmarkedPlaces;
      return PageBody(
        scrollKey: const PageStorageKey('want-to-try'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              'Want to Try',
              description:
                  '${saved.length} saved ${saved.length == 1 ? 'place' : 'places'}',
              action: FilledButton.icon(
                onPressed: () => showAddPlace(context, state),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add a Place'),
              ),
            ),
            const SizedBox(height: 20),
            if (saved.isEmpty)
              const EmptyNote(
                icon: Icons.bookmark_border_rounded,
                title: 'Room for your next find',
                message: 'Save a branch from Cravings or add a place you discovered.',
              ),
            for (final place in saved) ...[
              PaperCard(
                onTap: () => showRestaurant(context, state, place),
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: PlaceHeading(place)),
                          IconButton(
                            tooltip:
                                'Remove ${place.branchName} from Want to Try',
                            onPressed: state.isSavingBookmark(place.id)
                                ? null
                                : () async {
                                    try {
                                      await state.toggleBookmark(place);
                                    } catch (_) {
                                      // This card is removed optimistically. The page stays mounted.
                                      if (context.mounted) {
                                        showFeedback(
                                          context,
                                          'Couldn’t remove this bookmark. Try again.',
                                        );
                                      }
                                    }
                                  },
                            icon: const Icon(
                              Icons.bookmark_rounded,
                              color: InkColors.rust,
                            ),
                          ),
                        ],
                      ),
                      for (final tag in state.tagsFor(place.id))
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.label_outline_rounded,
                                size: 18,
                                color: InkColors.rust,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  tag.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () =>
                            showVisitForm(context, state, place: place),
                        icon: const Icon(Icons.edit_note_rounded, size: 20),
                        label: const Text('Log a Visit'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      );
    },
  );
}
