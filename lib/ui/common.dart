import 'package:flutter/material.dart';

import '../external_link.dart';
import '../models.dart';
import '../plate_state.dart';
import '../search.dart';
import 'theme.dart';

AppBar routeBar(BuildContext context, String title) => AppBar(
  leading: IconButton(
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    onPressed: () => Navigator.maybePop(context),
    icon: const Icon(Icons.arrow_back_rounded),
  ),
  title: Text(title),
);

class AreaField extends StatelessWidget {
  const AreaField({super.key, required this.area, required this.onChanged});

  final DiningArea area;
  final ValueChanged<DiningArea>? onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<DiningArea>(
    initialValue: area,
    isExpanded: true,
    decoration: const InputDecoration(
      labelText: 'Area',
      prefixIcon: Icon(Icons.place_outlined),
    ),
    items: [
      for (final choice in DiningArea.values)
        DropdownMenuItem(value: choice, child: Text(choice.label)),
    ],
    onChanged: onChanged == null
        ? null
        : (choice) {
            if (choice != null) onChanged!(choice);
          },
  );
}

class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.child,
    this.maxWidth = 780,
    this.scrollKey,
  });

  final Widget child;
  final double maxWidth;
  final PageStorageKey<String>? scrollKey;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final gutter = constraints.maxWidth >= 720 ? 32.0 : 16.0;
        return SingleChildScrollView(
          key: scrollKey,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: SizedBox(width: double.infinity, child: child),
            ),
          ),
        );
      },
    ),
  );
}

class PageHeader extends StatelessWidget {
  const PageHeader(this.title, {super.key, this.description, this.action});

  final String title;
  final String? description;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(title, style: editorial(48))),
        if (description != null) ...[
          const SizedBox(height: 6),
          Text(
            description!,
            style: const TextStyle(color: InkColors.muted, fontSize: 15),
          ),
        ],
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final button = action;
        if (button == null) return heading;
        if (constraints.maxWidth < 540 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.35) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [heading, const SizedBox(height: 14), button],
          );
        }
        return Row(
          children: [
            Expanded(child: heading),
            const SizedBox(width: 20),
            button,
          ],
        );
      },
    );
  }
}

class PaperCard extends StatelessWidget {
  const PaperCard({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: InkColors.sheet,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(17),
      side: const BorderSide(color: InkColors.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: onTap == null ? child : InkWell(onTap: onTap, child: child),
  );
}

class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.size = 48, this.olive = false});

  final IconData icon;
  final double size;
  final bool olive;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: olive ? InkColors.oliveWash : InkColors.hero,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(
        icon,
        color: olive ? InkColors.olive : InkColors.rust,
        size: size * .45,
      ),
    ),
  );
}

class EmptyNote extends StatelessWidget {
  const EmptyNote({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => PaperCard(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          IconTile(icon, size: 56),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center, style: editorial(32)),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: InkColors.muted, fontSize: 15),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    ),
  );
}

class Evidence extends StatelessWidget {
  const Evidence(this.source, {super.key});

  final DishSource source;

  @override
  Widget build(BuildContext context) {
    final verified = source == DishSource.menu;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: verified ? InkColors.oliveWash : InkColors.hero,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        child: Text(
          source.label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: verified ? InkColors.olive : InkColors.rust,
          ),
        ),
      ),
    );
  }
}

class PlaceHeading extends StatelessWidget {
  const PlaceHeading(
    this.place, {
    super.key,
    this.icon = Icons.restaurant_outlined,
  });

  final Place place;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconTile(icon),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              place.name,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              place.location,
              style: const TextStyle(color: InkColors.muted, fontSize: 13),
            ),
          ],
        ),
      ),
    ],
  );
}

void showFeedback(
  BuildContext context,
  String message, {
  SnackBarAction? action,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), action: action));
}

void openLink(BuildContext context, Uri url, String destination) {
  if (openExternalLink(url)) return;
  showFeedback(
    context,
    'Couldn’t open $destination. Check your connection and allow pop-ups.',
    action: SnackBarAction(
      label: 'Retry',
      onPressed: () {
        if (context.mounted) openLink(context, url, destination);
      },
    ),
  );
}

Future<void> toggleBookmark(
  BuildContext context,
  PlateState state,
  Place place,
) async {
  try {
    await state.toggleBookmark(place);
  } catch (_) {
    if (context.mounted) {
      showFeedback(context, 'Couldn’t update Want to Try. Try again.');
    }
  }
}

class InlineError extends StatelessWidget {
  const InlineError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    ),
  );
}

class OrderAgainLabel extends StatelessWidget {
  const OrderAgainLabel({super.key});

  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        Icons.check_circle_outline_rounded,
        size: 15,
        color: InkColors.olive,
      ),
      SizedBox(width: 4),
      Flexible(
        child: Text(
          'Order Again',
          style: TextStyle(
            color: InkColors.olive,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    ],
  );
}
