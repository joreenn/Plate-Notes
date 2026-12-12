import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models.dart';
import '../plate_state.dart';
import '../repository.dart';
import '../search.dart';
import 'add_place.dart';
import 'common.dart';
import 'theme.dart';

Future<void> showVisitForm(
  BuildContext context,
  PlateState state, {
  Place? place,
  Visit? visit,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) =>
        _VisitForm(state: state, initialPlace: place, original: visit),
  ),
);

void showVisit(BuildContext context, PlateState state, Visit visit) {
  Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => _VisitPage(state: state, id: visit.id),
    ),
  );
}

class VisitCard extends StatelessWidget {
  const VisitCard({super.key, required this.visit, required this.state});

  final Visit visit;
  final PlateState state;

  @override
  Widget build(BuildContext context) {
    final place = state.places[visit.placeId];
    return PaperCard(
      onTap: () => showVisit(context, state, visit),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 65,
              height: 65,
              child: VisitPhoto(state: state, visit: visit, thumbnail: true),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place?.branchName ?? 'Saved restaurant',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    formatDay(visit.day),
                    style: const TextStyle(
                      color: InkColors.muted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(visit.dishes.map((dish) => dish.name).join(' · ')),
                  if (visit.dishes.any((dish) => dish.orderAgain))
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: OrderAgainLabel(),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              color: InkColors.rust,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

class VisitPhoto extends StatefulWidget {
  const VisitPhoto({
    super.key,
    required this.state,
    required this.visit,
    this.thumbnail = false,
  });

  final PlateState state;
  final Visit visit;
  final bool thumbnail;

  @override
  State<VisitPhoto> createState() => _VisitPhotoState();
}

class _VisitPhotoState extends State<VisitPhoto> {
  Future<Uint8List?>? _photo;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(VisitPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visit.id != oldWidget.visit.id ||
        widget.visit.photoVersion != oldWidget.visit.photoVersion) {
      _load();
    }
  }

  void _load() {
    _photo = widget.visit.photoVersion == null
        ? null
        : widget.state.readPhoto(widget.visit.id);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _photo,
    builder: (context, snapshot) {
      final bytes = snapshot.data;
      if (bytes != null) return _VisitImage(bytes, thumbnail: widget.thumbnail);
      final failed =
          _photo != null && snapshot.connectionState == ConnectionState.done;
      return _PhotoPlaceholder(failed: failed, thumbnail: widget.thumbnail);
    },
  );
}

class _VisitImage extends StatelessWidget {
  const _VisitImage(this.bytes, {this.thumbnail = false});

  final Uint8List bytes;
  final bool thumbnail;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: Image.memory(
      bytes,
      semanticLabel: 'Visit photo',
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (context, _, _) =>
          _PhotoPlaceholder(failed: true, thumbnail: thumbnail),
    ),
  );
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder({required this.failed, required this.thumbnail});

  final bool failed;
  final bool thumbnail;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: InkColors.hero,
    child: Center(
      child: failed && !thumbnail
          ? const Text(
              'This photo couldn’t be displayed.',
              style: TextStyle(color: InkColors.muted),
            )
          : IconTile(
              failed ? Icons.broken_image_outlined : Icons.restaurant_outlined,
            ),
    ),
  );
}

class _VisitPage extends StatefulWidget {
  const _VisitPage({required this.state, required this.id});

  final PlateState state;
  final String id;

  @override
  State<_VisitPage> createState() => _VisitPageState();
}

class _VisitPageState extends State<_VisitPage> {
  var _deleting = false;

  Future<void> _delete() async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this visit?'),
        content: const Text(
          'The dishes, notes, and photo from this visit will be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete Visit'),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await widget.state.deleteVisit(widget.id);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _deleting = false);
      showFeedback(context, 'Couldn’t delete this visit. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.state,
    builder: (context, _) {
      final visit = widget.state.visit(widget.id);
      final place = visit == null ? null : widget.state.places[visit.placeId];
      return Scaffold(
        appBar: routeBar(context, 'Journal'),
        body: visit == null
            ? const Center(
                child: Text('This visit is no longer in the journal.'),
              )
            : PageBody(
                maxWidth: 680,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PageHeader(
                      place?.branchName ?? 'Saved restaurant',
                      description: formatDay(visit.day),
                      action: OutlinedButton.icon(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: _deleting
                            ? null
                            : () => showVisitForm(
                                context,
                                widget.state,
                                place: place,
                                visit: visit,
                              ),
                        label: const Text('Edit Visit'),
                      ),
                    ),
                    if (visit.photoVersion != null) ...[
                      const SizedBox(height: 20),
                      AspectRatio(
                        aspectRatio: 1.6,
                        child: VisitPhoto(state: widget.state, visit: visit),
                      ),
                    ],
                    const SizedBox(height: 20),
                    PaperCard(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text('Dishes', style: editorial(30)),
                            ),
                            for (final dish in visit.dishes) ...[
                              const Divider(height: 18),
                              Wrap(
                                spacing: 10,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    dish.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                  ),
                                  if (dish.orderAgain) const OrderAgainLabel(),
                                ],
                              ),
                            ],
                            if (visit.spendCentavos case final spend?) ...[
                              const Divider(height: 20),
                              Text(
                                'Total spend · ${formatSpend(spend)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if (visit.note.isNotEmpty) ...[
                              const Divider(height: 20),
                              const Text(
                                'Notes',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                visit.note,
                                style: const TextStyle(fontSize: 15),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _deleting ? null : _delete,
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: Text(_deleting ? 'Deleting…' : 'Delete Visit'),
                      ),
                    ),
                  ],
                ),
              ),
      );
    },
  );
}

class _DishDraft {
  _DishDraft([VisitDish? dish])
    : id = dish?.id ?? newId(),
      name = TextEditingController(text: dish?.name ?? ''),
      orderAgain = dish?.orderAgain ?? false;

  final String id;
  final TextEditingController name;
  bool orderAgain;
}

class _VisitForm extends StatefulWidget {
  const _VisitForm({required this.state, this.initialPlace, this.original});

  final PlateState state;
  final Place? initialPlace;
  final Visit? original;

  @override
  State<_VisitForm> createState() => _VisitFormState();
}

class _VisitFormState extends State<_VisitForm> {
  final _form = GlobalKey<FormState>();
  late final _id = widget.original?.id ?? newId();
  late Place? _place = widget.initialPlace;
  late DateTime _day =
      widget.original?.day ?? DateUtils.dateOnly(DateTime.now());
  late final _dishes = [
    for (final dish in widget.original?.dishes ?? <VisitDish>[])
      _DishDraft(dish),
  ];
  late final _note = TextEditingController(text: widget.original?.note);
  late final _spend = TextEditingController(
    text: widget.original?.spendCentavos == null
        ? ''
        : (widget.original!.spendCentavos! / 100).toStringAsFixed(2),
  );
  final _picker = ImagePicker();
  var _photoChange = PhotoChange.keep;
  Uint8List? _newPhoto;
  String? _photoError;
  String? _saveError;
  bool _missingPlace = false;
  bool _picking = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (_dishes.isEmpty) _dishes.add(_DishDraft());
  }

  @override
  void dispose() {
    for (final dish in _dishes) {
      dish.name.dispose();
    }
    _note.dispose();
    _spend.dispose();
    super.dispose();
  }

  Future<void> _choosePlace() async {
    final place = await showDialog<Place>(
      context: context,
      builder: (_) => _PlacePicker(state: widget.state),
    );
    if (!mounted || place == null) return;
    setState(() {
      _place = place;
      _missingPlace = false;
    });
  }

  Future<void> _chooseDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(1900),
      lastDate: _day.isAfter(today) ? _day : today,
    );
    if (mounted && picked != null) setState(() => _day = picked);
  }

  void _removeDish(int index) {
    final removed = _dishes[index];
    setState(() => _dishes.removeAt(index));
    // Let the tagged field unmount before releasing its controller.
    WidgetsBinding.instance.addPostFrameCallback((_) => removed.name.dispose());
  }

  Future<void> _pickPhoto() async {
    setState(() {
      _picking = true;
      _photoError = null;
    });
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery);
      if (!mounted || file == null) return;
      if (await file.length() > 12 * 1024 * 1024) {
        if (mounted) {
          setState(() => _photoError = 'Choose a photo smaller than 12 MB.');
        }
        return;
      }
      final bytes = await file.readAsBytes();
      if (!_supportedImage(bytes)) {
        if (mounted) {
          setState(
            () => _photoError = 'Choose a JPEG, PNG, WebP, or GIF photo.',
          );
        }
        return;
      }
      final codec = await ui.instantiateImageCodec(bytes);
      try {
        final image = await codec.getNextFrame();
        image.image.dispose();
      } finally {
        codec.dispose();
      }
      if (mounted) {
        setState(() {
          _newPhoto = bytes;
          _photoChange = PhotoChange.replace;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _photoError = 'Couldn’t read this photo. Choose another image.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  bool _supportedImage(Uint8List bytes) {
    if (bytes.length < 12) return false;
    return (bytes[0] == 0xff && bytes[1] == 0xd8 && bytes[2] == 0xff) ||
        (bytes[0] == 0x89 &&
            String.fromCharCodes(bytes.sublist(1, 4)) == 'PNG') ||
        (String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
            String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') ||
        [
          'GIF87a',
          'GIF89a',
        ].contains(String.fromCharCodes(bytes.sublist(0, 6)));
  }

  int? _parseSpend(String input) {
    final amount = input.trim();
    if (!RegExp(r'^(?:\d{1,9}|\d{1,3}(?:,\d{3}){1,2})(?:\.\d{1,2})?$')
        .hasMatch(amount)) {
      return null;
    }
    final parts = amount.replaceAll(',', '').split('.');
    return int.parse(parts.first) * 100 +
        (parts.length == 2 ? int.parse(parts.last.padRight(2, '0')) : 0);
  }

  Future<void> _save() async {
    if (_picking || _saving) return;
    final valid = _form.currentState!.validate();
    final place = _place;
    setState(() {
      _missingPlace = place == null;
      _saveError = null;
    });
    if (place == null || !valid) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _saving = true);
    final time = DateTime.now().microsecondsSinceEpoch;
    final visit = Visit(
      id: _id,
      placeId: place.id,
      day: _day,
      createdAt: widget.original?.createdAt ?? time,
      dishes: [
        for (final dish in _dishes)
          VisitDish(
            id: dish.id,
            name: tidy(dish.name.text),
            orderAgain: dish.orderAgain,
          ),
      ],
      note: _note.text.trim(),
      spendCentavos: _parseSpend(_spend.text),
      photoVersion: _photoChange == PhotoChange.replace ? time : null,
    );
    try {
      await widget.state.saveVisit(
        place,
        visit,
        photoChange: _photoChange,
        photoBytes: _newPhoto,
      );
      if (mounted) {
        showFeedback(context, 'Visit saved on this device.');
        Navigator.pop(context);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = _photoChange == PhotoChange.replace
            ? 'Couldn’t save this visit. Try again, or remove the photo if storage is full.'
            : 'Couldn’t save this visit. Check that browser storage is available and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final original = widget.original;
    final newPhoto = _newPhoto;
    final storedPhoto =
        _photoChange == PhotoChange.keep && original?.photoVersion != null;
    return Scaffold(
      appBar: routeBar(context, 'Journal'),
      body: PageBody(
        maxWidth: 620,
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(original == null ? 'Log a Visit' : 'Edit Visit'),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _saving ? null : _choosePlace,
                icon: const Icon(Icons.place_outlined),
                label: Text(
                  _place?.branchName ?? 'Choose restaurant',
                  textAlign: TextAlign.center,
                ),
              ),
              if (_missingPlace)
                const InlineError('Choose the restaurant branch you visited.'),
              const SizedBox(height: 9),
              OutlinedButton.icon(
                onPressed: _saving ? null : _chooseDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text('Visit date · ${formatDay(_day)}'),
              ),
              const SizedBox(height: 20),
              Semantics(
                header: true,
                child: Text('What did you order?', style: editorial(33)),
              ),
              const SizedBox(height: 10),
              for (final (index, dish) in _dishes.indexed)
                Padding(
                  key: ValueKey(dish.id),
                  padding: const EdgeInsets.only(bottom: 8),
                  child: PaperCard(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(11, 11, 11, 3),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: dish.name,
                                  enabled: !_saving,
                                  maxLength: 120,
                                  decoration: InputDecoration(
                                    labelText: 'Dish ${index + 1}',
                                    counterText: '',
                                  ),
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  validator: (value) =>
                                      tidy(value ?? '').isEmpty
                                      ? 'Enter a dish name.'
                                      : null,
                                ),
                              ),
                              if (_dishes.length > 1)
                                IconButton(
                                  onPressed: _saving
                                      ? null
                                      : () => _removeDish(index),
                                  tooltip: 'Remove dish ${index + 1}',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                  ),
                                ),
                            ],
                          ),
                          CheckboxListTile(
                            title: const Text('Order Again'),
                            value: dish.orderAgain,
                            onChanged: _saving
                                ? null
                                : (value) => setState(
                                    () => dish.orderAgain = value ?? false,
                                  ),
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _saving
                      ? null
                      : () => setState(() => _dishes.add(_DishDraft())),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add a Dish'),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                enabled: !_saving,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                ),
                minLines: 2,
                maxLines: 4,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 9),
              TextFormField(
                controller: _spend,
                enabled: !_saving,
                decoration: const InputDecoration(
                  labelText: 'Total spend (optional)',
                  prefixText: '₱ ',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  return text.isNotEmpty && _parseSpend(text) == null
                      ? 'Enter a peso amount such as 450.50.'
                      : null;
                },
              ),
              const SizedBox(height: 14),
              if (newPhoto != null || storedPhoto)
                AspectRatio(
                  aspectRatio: 2,
                  child: newPhoto != null
                      ? _VisitImage(newPhoto)
                      : VisitPhoto(state: widget.state, visit: original!),
                ),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _picking || _saving ? null : _pickPhoto,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(
                      _picking
                          ? 'Reading photo…'
                          : newPhoto != null || storedPhoto
                          ? 'Change Photo'
                          : 'Add Photo (optional)',
                    ),
                  ),
                  if (newPhoto != null || storedPhoto)
                    TextButton(
                      onPressed: _picking || _saving
                          ? null
                          : () => setState(() {
                              _newPhoto = null;
                              _photoError = null;
                              _photoChange = PhotoChange.remove;
                            }),
                      child: const Text('Remove Photo'),
                    ),
                ],
              ),
              if (_photoError != null) InlineError(_photoError!),
              if (_saveError != null) InlineError(_saveError!),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _saving || _picking ? null : _save,
                child: Text(_saving ? 'Saving…' : 'Save Visit'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlacePicker extends StatefulWidget {
  const _PlacePicker({required this.state});

  final PlateState state;

  @override
  State<_PlacePicker> createState() => _PlacePickerState();
}

class _PlacePickerState extends State<_PlacePicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final all = widget.state.places.values.where((place) {
      final text = normalizeKeyword(
        '${place.branchName} ${place.area} ${place.neighborhood}',
      );
      return normalizeKeyword(_query).split(' ').every(text.contains);
    }).toList()..sort(comparePlaces);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SizedBox(
          height: 500,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Choose a restaurant',
                              style: editorial(31),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close_rounded),
                            tooltip: 'Close restaurant picker',
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        onChanged: (text) => setState(() => _query = text),
                        decoration: const InputDecoration(
                          labelText: 'Search restaurants',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add a Place'),
                          onPressed: () async {
                            final place = await showAddPlace(
                              context,
                              widget.state,
                              bookmark: false,
                            );
                            if (context.mounted && place != null) {
                              Navigator.pop(context, place);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (all.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: Text('No matching branches.')),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                  sliver: SliverList.builder(
                    itemCount: all.length,
                    itemBuilder: (context, index) {
                      final place = all[index];
                      return ListTile(
                        title: Text(place.branchName),
                        subtitle: Text(place.area),
                        onTap: () => Navigator.pop(context, place),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
