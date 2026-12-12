import 'package:flutter/material.dart';

import '../maps.dart';
import '../models.dart';
import '../plate_state.dart';
import 'common.dart';

Future<Place?> showAddPlace(
  BuildContext context,
  PlateState state, {
  bool bookmark = true,
}) => Navigator.of(context).push<Place>(
  MaterialPageRoute(
    builder: (_) => _AddPlacePage(state: state, bookmark: bookmark),
  ),
);

class _AddPlacePage extends StatefulWidget {
  const _AddPlacePage({required this.state, required this.bookmark});

  final PlateState state;
  final bool bookmark;

  @override
  State<_AddPlacePage> createState() => _AddPlacePageState();
}

class _AddPlacePageState extends State<_AddPlacePage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _branch = TextEditingController();
  late final _area = TextEditingController(text: tidy(widget.state.area));
  final _link = TextEditingController();
  final _tag = TextEditingController();
  late bool _bookmark = widget.bookmark;
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_name, _branch, _area, _link, _tag]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final place = Place(
      id: 'local-${newId()}',
      name: tidy(_name.text),
      branch: tidy(_branch.text),
      area: tidy(_area.text),
      mapsLink: validatedMapsLink(_link.text)?.toString(),
    );
    if (widget.state.hasPlace(place)) {
      setState(
        () => _error = 'This branch is already in Plate Notes. Look it up in Cravings or choose it for your visit.',
      );
      return;
    }
    final tagName = tidy(_tag.text);
    final tag = tagName.isEmpty
        ? null
        : DishTag(id: newId(), placeId: place.id, name: tagName);
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await widget.state.addPlace(place, tag, bookmark: _bookmark);
      if (mounted) Navigator.of(context).pop(place);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Couldn’t save this place on your device. Try again.';
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: routeBar(context, 'Want to Try'),
    body: PageBody(
      maxWidth: 620,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeader('Add a Place'),
            const SizedBox(height: 20),
            TextFormField(
              controller: _name,
              enabled: !_saving,
              maxLength: 120,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Place name',
                counterText: '',
              ),
              validator: (value) => tidy(value ?? '').isEmpty
                  ? 'Enter the restaurant name.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _area,
              enabled: !_saving,
              maxLength: 100,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Area',
                hintText: 'e.g. Makati',
                counterText: '',
              ),
              validator: (value) => tidy(value ?? '').isEmpty
                  ? 'Enter the city or neighborhood.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _branch,
              enabled: !_saving,
              maxLength: 100,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Branch (optional)',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _tag,
              enabled: !_saving,
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Dish tag (optional)',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _link,
              enabled: !_saving,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Google Maps share link (optional)',
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                return text.isNotEmpty && validatedMapsLink(text) == null
                    ? 'Paste an HTTPS link from Google Maps.'
                    : null;
              },
            ),
            const SizedBox(height: 6),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Save to Want to Try'),
              value: _bookmark,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _bookmark = value ?? false),
            ),
            if (_error != null) InlineError(_error!),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save Place'),
            ),
          ],
        ),
      ),
    ),
  );
}
