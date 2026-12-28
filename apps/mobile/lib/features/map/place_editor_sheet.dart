import 'dart:async';

import 'package:flutter/material.dart';

import 'map_place_sheet.dart';
import 'sheet_close_button.dart';

const _mutedText = Color(0xFF98A3B1);

/// What sort of place a rider has kept.
enum PersonalPlaceCategory {
  cafe('Café', Icons.local_cafe),
  fuel('Fuel', Icons.local_gas_station),
  charger('Charger', Icons.ev_station),
  viewpoint('Viewpoint', Icons.landscape_outlined),
  meetup('Meetup', Icons.groups_outlined),
  custom('Custom', Icons.place_outlined);

  const PersonalPlaceCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// A rider's own place, as these sheets show and edit it. The host maps it to
/// and from whatever it stores.
@immutable
class PersonalPlaceView {
  const PersonalPlaceView({
    this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.category = PersonalPlaceCategory.custom,
    this.notes,
    this.collection,
  });

  /// Null for a place that has not been saved yet.
  final String? id;
  final String name;
  final PersonalPlaceCategory category;
  final double latitude;
  final double longitude;
  final String? notes;
  final String? collection;
}

typedef PlaceCoordinates = ({double latitude, double longitude});

String formatPlaceCoordinates(double latitude, double longitude) =>
    '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';

/// Creates or edits one personal place.
class PlaceEditorSheet extends StatefulWidget {
  const PlaceEditorSheet({
    super.key,
    required this.initial,
    required this.onSave,
    this.onDelete,
    this.onMovePin,
    this.onFinished,
  });

  /// With no [PersonalPlaceView.id] this is a new place.
  final PersonalPlaceView initial;

  /// Receives trimmed text, with empty optional fields as null.
  final Future<void> Function(PersonalPlaceView place) onSave;

  /// Offered only for a place that already exists, after a confirmation.
  final Future<void> Function()? onDelete;

  /// Lets the host move the pin on its own map: called with where the pin is,
  /// and completes with where it was put, or null if the rider backed out.
  final Future<PlaceCoordinates?> Function(PlaceCoordinates current)? onMovePin;

  /// Called once the place has been saved or deleted.
  final VoidCallback? onFinished;

  static Future<void> show(
    BuildContext context, {
    required PersonalPlaceView initial,
    required Future<void> Function(PersonalPlaceView place) onSave,
    Future<void> Function()? onDelete,
    Future<PlaceCoordinates?> Function(PlaceCoordinates current)? onMovePin,
  }) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => PlaceEditorSheet(
      initial: initial,
      onSave: onSave,
      onDelete: onDelete,
      onMovePin: onMovePin,
      onFinished: () => Navigator.of(sheetContext).pop(),
    ),
  );

  @override
  State<PlaceEditorSheet> createState() => _PlaceEditorSheetState();
}

class _PlaceEditorSheetState extends State<PlaceEditorSheet> {
  late final _name = TextEditingController(text: widget.initial.name);
  late final _notes = TextEditingController(text: widget.initial.notes);
  late final _collection = TextEditingController(
    text: widget.initial.collection,
  );
  late PersonalPlaceCategory _category = widget.initial.category;
  late PlaceCoordinates _point = (
    latitude: widget.initial.latitude,
    longitude: widget.initial.longitude,
  );
  bool _busy = false;
  String? _nameError;
  String? _error;

  bool get _isNew => widget.initial.id == null;

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    _collection.dispose();
    super.dispose();
  }

  static String? _optional(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _run(Future<void> Function() action, String failure) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on Object {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = failure;
        });
      }
      return;
    }
    if (mounted) widget.onFinished?.call();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Give this place a name');
      return;
    }
    await _run(
      () => widget.onSave(
        PersonalPlaceView(
          id: widget.initial.id,
          name: name,
          category: _category,
          latitude: _point.latitude,
          longitude: _point.longitude,
          notes: _optional(_notes),
          collection: _optional(_collection),
        ),
      ),
      'Could not save this place. Try again.',
    );
  }

  Future<void> _delete() async {
    if (!await confirmDeletePlace(context, widget.initial.name) || !mounted) {
      return;
    }
    await _run(widget.onDelete!, 'Could not delete this place. Try again.');
  }

  Future<void> _movePin() async {
    final moved = await widget.onMovePin!(_point);
    if (moved != null && mounted) setState(() => _point = moved);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isNew ? 'Save a place' : 'Edit place',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                const SheetCloseButton(),
              ],
            ),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('place-name-field'),
                      controller: _name,
                      textCapitalization: TextCapitalization.sentences,
                      maxLength: 80,
                      onChanged: (_) {
                        if (_nameError != null) {
                          setState(() => _nameError = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Name',
                        errorText: _nameError,
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final category in PersonalPlaceCategory.values)
                          PlaceChoiceChip(
                            key: Key('place-category-${category.name}'),
                            icon: category.icon,
                            label: category.label,
                            selected: _category == category,
                            onSelected: () =>
                                setState(() => _category = category),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('place-notes-field'),
                      controller: _notes,
                      textCapitalization: TextCapitalization.sentences,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: 'Notes (optional)',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('place-collection-field'),
                      controller: _collection,
                      textCapitalization: TextCapitalization.sentences,
                      maxLength: 60,
                      decoration: const InputDecoration(
                        labelText: 'Collection (optional)',
                        hintText: 'For example, Wales trip',
                        counterText: '',
                      ),
                    ),
                    ListTile(
                      key: const Key('place-coordinates'),
                      contentPadding: EdgeInsets.zero,
                      minTileHeight: 56,
                      leading: const Icon(Icons.my_location),
                      title: Text(
                        formatPlaceCoordinates(
                          _point.latitude,
                          _point.longitude,
                        ),
                      ),
                      trailing: widget.onMovePin == null
                          ? null
                          : TextButton(
                              key: const Key('place-move-pin'),
                              onPressed: _busy ? null : _movePin,
                              child: const Text('Move pin'),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 8),
              Text(
                error,
                key: const Key('place-editor-error'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                if (!_isNew && widget.onDelete != null) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('place-editor-delete'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 56),
                      ),
                      onPressed: _busy ? null : _delete,
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete'),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('place-editor-save'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 56),
                    ),
                    onPressed: _busy ? null : _save,
                    icon: const Icon(Icons.check),
                    label: const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Every place the rider has saved: search, filter, open, go.
class MyPlacesSheet extends StatefulWidget {
  const MyPlacesSheet({
    super.key,
    required this.places,
    required this.onOpen,
    this.onNavigate,
    this.onCreate,
  });

  final List<PersonalPlaceView> places;
  final void Function(PersonalPlaceView place) onOpen;
  final void Function(PersonalPlaceView place)? onNavigate;
  final VoidCallback? onCreate;

  /// Opens the browser. Every action closes it first, so the list is never left
  /// showing something the action has since changed.
  static Future<void> show(
    BuildContext context, {
    required List<PersonalPlaceView> places,
    required void Function(PersonalPlaceView place) onOpen,
    void Function(PersonalPlaceView place)? onNavigate,
    VoidCallback? onCreate,
  }) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) {
      void close() => Navigator.of(sheetContext).pop();
      return MyPlacesSheet(
        places: places,
        onOpen: (place) {
          close();
          onOpen(place);
        },
        onNavigate: onNavigate == null
            ? null
            : (place) {
                close();
                onNavigate(place);
              },
        onCreate: onCreate == null
            ? null
            : () {
                close();
                onCreate();
              },
      );
    },
  );

  @override
  State<MyPlacesSheet> createState() => _MyPlacesSheetState();
}

class _MyPlacesSheetState extends State<MyPlacesSheet> {
  final _search = TextEditingController();
  PersonalPlaceCategory? _category;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<PersonalPlaceView> get _matches {
    final query = _search.text.trim().toLowerCase();
    return [
      for (final place in widget.places)
        if ((_category == null || place.category == _category) &&
            (query.isEmpty ||
                [
                  place.name,
                  place.notes,
                  place.collection,
                ].any((text) => text?.toLowerCase().contains(query) ?? false)))
          place,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches;
    // Only categories in use: a filter that can only empty the list is clutter.
    final categories = [
      for (final category in PersonalPlaceCategory.values)
        if (widget.places.any((place) => place.category == category)) category,
    ];
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          12 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'My places',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (widget.onCreate case final create?)
                  IconButton.filledTonal(
                    key: const Key('my-places-add'),
                    tooltip: 'Add a place',
                    constraints: const BoxConstraints.tightFor(
                      width: 56,
                      height: 56,
                    ),
                    onPressed: create,
                    icon: const Icon(Icons.add),
                  ),
                const SizedBox(width: 8),
                const SheetCloseButton(),
              ],
            ),
            if (widget.places.isNotEmpty) ...[
              const SizedBox(height: 8),
              TextField(
                key: const Key('my-places-search'),
                controller: _search,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Search my places',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ],
            if (categories.length > 1) ...[
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    PlaceChoiceChip(
                      key: const Key('my-places-filter-all'),
                      label: 'All',
                      selected: _category == null,
                      onSelected: () => setState(() => _category = null),
                    ),
                    for (final category in categories) ...[
                      const SizedBox(width: 8),
                      PlaceChoiceChip(
                        key: Key('my-places-filter-${category.name}'),
                        icon: category.icon,
                        label: category.label,
                        selected: _category == category,
                        onSelected: () => setState(() => _category = category),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            if (matches.isEmpty)
              Padding(
                key: const Key('my-places-empty'),
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  widget.places.isEmpty
                      ? 'No saved places yet. Press and hold the map, or tap a '
                            'pin and choose Save.'
                      : 'No saved places match.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _mutedText),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: matches.length,
                  itemBuilder: (context, index) => _buildRow(matches[index]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(PersonalPlaceView place) {
    final detail = [?place.collection, ?place.notes].join(' · ');
    return ListTile(
      key: Key('my-place-${place.id}'),
      contentPadding: EdgeInsets.zero,
      minTileHeight: 64,
      leading: Icon(place.category.icon),
      title: Text(place.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        detail.isEmpty ? place.category.label : detail,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: () => widget.onOpen(place),
      trailing: widget.onNavigate == null
          ? null
          : IconButton(
              key: Key('my-place-go-${place.id}'),
              tooltip: 'Go to ${place.name}',
              constraints: const BoxConstraints.tightFor(width: 56, height: 56),
              onPressed: () => widget.onNavigate!(place),
              icon: const Icon(Icons.navigation),
            ),
    );
  }
}
