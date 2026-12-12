import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'plate_state.dart';
import 'repository.dart';
import 'ui/common.dart';
import 'ui/cravings.dart';
import 'ui/journal.dart';
import 'ui/theme.dart';
import 'ui/want_to_try.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PlateNotesApp());
}

class PlateNotesApp extends StatefulWidget {
  const PlateNotesApp({super.key});

  @override
  State<PlateNotesApp> createState() => _PlateNotesAppState();
}

class _PlateNotesAppState extends State<PlateNotesApp> {
  final _semantics = SemanticsBinding.instance.ensureSemantics();
  late Future<PlateState> _startup = _openLibrary();

  @override
  void dispose() {
    _semantics.dispose();
    super.dispose();
  }

  Future<PlateState> _openLibrary() async {
    final catalog = await loadCatalog();
    final repository = await PlateRepository.open();
    try {
      return PlateState(repository, catalog, await repository.load());
    } catch (_) {
      await repository.close();
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Plate Notes',
    debugShowCheckedModeBanner: false,
    theme: plateTheme(),
    home: FutureBuilder<PlateState>(
      future: _startup,
      builder: (context, snapshot) {
        if (snapshot.data case final state?) return _Home(state: state);
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: snapshot.hasError
                  ? SizedBox(
                      width: 480,
                      child: EmptyNote(
                        icon: Icons.folder_off_outlined,
                        title: 'Couldn’t open Plate Notes',
                        message: 'Check that this browser can save site data, then try again.',
                        action: FilledButton(
                          onPressed: () =>
                              setState(() => _startup = _openLibrary()),
                          child: const Text('Retry'),
                        ),
                      ),
                    )
                  : const CircularProgressIndicator(
                      semanticsLabel: 'Opening Plate Notes',
                    ),
            ),
          ),
        );
      },
    ),
  );
}

class _Home extends StatefulWidget {
  const _Home({required this.state});

  final PlateState state;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  int _tab = 0;
  late final _pages = [
    CravingsPage(state: widget.state),
    WantToTryPage(state: widget.state),
    JournalPage(state: widget.state),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        const _Masthead(),
        Expanded(
          child: IndexedStack(index: _tab, children: _pages),
        ),
      ],
    ),
    bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
        ? null
        : _Tabs(
            selected: _tab,
            onSelect: (tab) {
              FocusManager.instance.primaryFocus?.unfocus();
              setState(() => _tab = tab);
            },
          ),
  );
}

class _Masthead extends StatelessWidget {
  const _Masthead();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: InkColors.sheet,
      border: Border(bottom: BorderSide(color: InkColors.line)),
    ),
    child: SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final gutter = constraints.maxWidth >= 720 ? 32.0 : 16.0;
          return Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: gutter, vertical: 13),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/images/mark.png',
                        width: 37,
                        height: 37,
                        excludeFromSemantics: true,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Flexible(child: Text('Plate Notes', style: editorial(33))),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.selected, required this.onSelect});

  final int selected;
  final ValueChanged<int> onSelect;

  static const choices = [
    ('Cravings', Icons.restaurant_rounded),
    ('Want to Try', Icons.bookmark_border_rounded),
    ('Journal', Icons.menu_book_outlined),
  ];

  @override
  Widget build(BuildContext context) => Material(
    color: InkColors.sheet,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: InkColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 510),
            child: Row(
              children: [
                for (final (index, choice) in choices.indexed)
                  Expanded(
                    child: Semantics(
                      selected: index == selected,
                      button: true,
                      child: InkWell(
                        onTap: () => onSelect(index),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(3, 8, 3, 9),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: index == selected
                                      ? InkColors.blush
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 4,
                                  ),
                                  child: Icon(
                                    choice.$2,
                                    size: 21,
                                    color: index == selected
                                        ? InkColors.rust
                                        : InkColors.muted,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                choice.$1,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: index == selected
                                      ? InkColors.rust
                                      : InkColors.muted,
                                  fontWeight: index == selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
