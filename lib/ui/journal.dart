import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../plate_state.dart';
import 'common.dart';
import 'theme.dart';
import 'visit.dart';

class JournalPage extends StatefulWidget {
  const JournalPage({super.key, required this.state});

  final PlateState state;

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  final _search = TextEditingController();
  bool _orderAgain = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.state,
    builder: (context, _) {
      final entries = widget.state.journal(
        _search.text,
        orderAgain: _orderAgain,
      );
      final controls = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            'Journal',
            description: 'Saved on this device',
            action: FilledButton.icon(
              onPressed: () => showVisitForm(context, widget.state),
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text('Log a Visit'),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Search journal by restaurant or dish',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear journal search',
                      icon: const Icon(Icons.close_rounded, size: 19),
                      onPressed: () => setState(_search.clear),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('Order Again'),
                selected: _orderAgain,
                avatar: _orderAgain
                    ? null
                    : const Icon(Icons.check_circle_outline_rounded, size: 18),
                onSelected: (value) => setState(() => _orderAgain = value),
              ),
            ),
          ),
          if (entries.isEmpty)
            EmptyNote(
              icon: Icons.menu_book_outlined,
              title: _orderAgain || _search.text.trim().isNotEmpty
                  ? 'No matching visits'
                  : 'Your first entry starts here',
              message: _orderAgain
                  ? 'Mark a dish Order Again when you log or edit a visit.'
                  : _search.text.trim().isNotEmpty
                  ? 'Try a different restaurant or dish name.'
                  : 'Log a meal to remember what you ate and what you’d order again.',
            ),
        ],
      );
      return SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final gutter = constraints.maxWidth >= 720 ? 32.0 : 16.0;
            final side = math.max(gutter, (constraints.maxWidth - 780) / 2);
            return ListView.builder(
              key: const PageStorageKey('journal'),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(side, gutter, side, 32),
              itemCount: entries.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) return controls;
                if (index == entries.length + 1) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 14),
                    child: Text(
                      'Your saved places, visits, and photos stay in this browser or Home Screen app.',
                      style: TextStyle(color: InkColors.muted, fontSize: 13),
                    ),
                  );
                }
                final visit = entries[index - 1];
                return Padding(
                  key: ValueKey(visit.id),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: VisitCard(visit: visit, state: widget.state),
                );
              },
            );
          },
        ),
      );
    },
  );
}
