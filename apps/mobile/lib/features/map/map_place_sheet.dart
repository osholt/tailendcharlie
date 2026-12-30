import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';
import 'sheet_close_button.dart';

const _mutedText = TecColors.textMuted;

/// What a [MapPlaceSheet] is about.
enum MapPlaceKind {
  droppedPin('Dropped pin', Icons.place_outlined, Color(0xFFFF7A1A)),
  personal('My place', Icons.bookmark_outline, Color(0xFFFF7A1A)),
  cafe('Biker café', Icons.local_cafe, Color(0xFFFFC857)),
  fuel('Fuel station', Icons.local_gas_station, Color(0xFF7BD389)),
  charger('Charger', Icons.ev_station, Color(0xFF4DD0E1)),
  discovery('Discovery', Icons.route, Color(0xFFF97316));

  const MapPlaceKind(this.label, this.icon, this.colour);

  final String label;
  final IconData icon;
  final Color colour;

  /// Whether the place is already on the public map, so a rider corrects it
  /// rather than adding it.
  bool get isPublic => switch (this) {
    droppedPin || personal => false,
    cafe || fuel || charger || discovery => true,
  };
}

/// Everything the sheet shows about one place. Plain values, so any pin on the
/// map can be described without this file knowing where it came from.
@immutable
class MapPlaceSheetData {
  const MapPlaceSheetData({
    required this.title,
    required this.kind,
    required this.latitude,
    required this.longitude,
    this.subtitle,
    this.attribution,
    this.externalUrl,
    this.isSaved = false,
    this.statusLine,
    this.sourceId,
    this.sourceNamespace,
  });

  final String title;
  final String? subtitle;
  final MapPlaceKind kind;
  final double latitude;
  final double longitude;

  /// Who the data came from. Always visible when present: some sources require
  /// it.
  final String? attribution;
  final String? externalUrl;
  final bool isSaved;

  /// Price, availability, opening state or review status, in one line.
  final String? statusLine;

  /// The place's identity in its source, carried through to a suggestion.
  final String? sourceId;
  final String? sourceNamespace;
}

/// What a rider says about a public place.
enum MapPlaceReport {
  stillOpen('Still open'),
  closed('Closed'),
  movedPin('Moved pin'),
  wrongDetails('Wrong details'),
  notBikerFriendly('Not biker friendly');

  const MapPlaceReport(this.label);

  final String label;
}

/// A suggestion for the public map, ready for the host to queue.
@immutable
class MapPlaceSuggestion {
  const MapPlaceSuggestion({required this.place, this.report, this.note});

  final MapPlaceSheetData place;

  /// Null when the rider is adding a place that is not on the public map yet.
  final MapPlaceReport? report;

  /// Trimmed, and null rather than empty.
  final String? note;

  bool get isAddition => report == null;
}

/// The one sheet for a tapped pin or a long-pressed point.
///
/// The three things a rider wants with gloves on are in one row at the top.
/// Everything else is behind **More**, so the map itself carries none of it.
///
/// An action whose callback is null is not drawn, except [onNavigate], which is
/// drawn disabled: a route may be calculating and the button should not jump.
class MapPlaceSheet extends StatefulWidget {
  const MapPlaceSheet({
    super.key,
    required this.data,
    required this.onNavigate,
    this.routeVia = false,
    this.onAddStop,
    this.onToggleSave,
    this.onSubmitPublicSuggestion,
    this.onShareWithGroup,
    this.onVisits,
    this.onEdit,
    this.onDelete,
    this.onOpenLink,
  });

  final MapPlaceSheetData data;
  final VoidCallback? onNavigate;

  /// Says **Route via** instead of **Go here**, for a rider already following a
  /// route.
  final bool routeVia;
  final VoidCallback? onAddStop;

  /// Called with the state the rider asked for. The button changes once this
  /// completes, and a failure is said out loud.
  final Future<void> Function(bool save)? onToggleSave;
  final Future<void> Function(MapPlaceSuggestion suggestion)?
  onSubmitPublicSuggestion;
  final VoidCallback? onShareWithGroup;

  final VoidCallback? onVisits;

  /// Personal places only.
  final VoidCallback? onEdit;

  /// Personal places only. Called after the rider has confirmed.
  final VoidCallback? onDelete;
  final void Function(String url)? onOpenLink;

  /// Opens the sheet. Actions that lead somewhere else close it first; saving
  /// and suggesting leave it open so the rider sees the result.
  static Future<void> show(
    BuildContext context, {
    required MapPlaceSheetData data,
    required VoidCallback? onNavigate,
    bool routeVia = false,
    VoidCallback? onAddStop,
    Future<void> Function(bool save)? onToggleSave,
    Future<void> Function(MapPlaceSuggestion suggestion)?
    onSubmitPublicSuggestion,
    VoidCallback? onShareWithGroup,
    VoidCallback? onVisits,
    VoidCallback? onEdit,
    VoidCallback? onDelete,
    void Function(String url)? onOpenLink,
  }) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) {
      VoidCallback? closing(VoidCallback? action) => action == null
          ? null
          : () {
              Navigator.of(sheetContext).pop();
              action();
            };
      return MapPlaceSheet(
        data: data,
        routeVia: routeVia,
        onNavigate: closing(onNavigate),
        onAddStop: closing(onAddStop),
        onToggleSave: onToggleSave,
        onSubmitPublicSuggestion: onSubmitPublicSuggestion,
        onShareWithGroup: closing(onShareWithGroup),
        onVisits: closing(onVisits),
        onEdit: closing(onEdit),
        onDelete: closing(onDelete),
        onOpenLink: onOpenLink,
      );
    },
  );

  @override
  State<MapPlaceSheet> createState() => _MapPlaceSheetState();
}

class _MapPlaceSheetState extends State<MapPlaceSheet> {
  final _note = TextEditingController();
  late bool _saved = widget.data.isSaved;
  bool _saving = false;
  MapPlaceReport? _report;
  bool _sending = false;
  bool _sent = false;
  String? _error;

  @override
  void didUpdateWidget(MapPlaceSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.isSaved != widget.data.isSaved) {
      _saved = widget.data.isSaved;
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// Saving is one tap. Taking a place out of My places loses its notes too, so
  /// that asks first.
  Future<void> _toggleSave() async {
    final wanted = !_saved;
    if (!wanted && !await confirmDeletePlace(context, widget.data.title)) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onToggleSave!(wanted);
      if (mounted) setState(() => _saved = wanted);
    } on Object {
      if (mounted) {
        setState(
          () => _error = wanted
              ? 'Could not save this place. Try again.'
              : 'Could not remove this place. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _sendSuggestion() async {
    final note = _note.text.trim();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSubmitPublicSuggestion!(
        MapPlaceSuggestion(
          place: widget.data,
          report: _report,
          note: note.isEmpty ? null : note,
        ),
      );
      if (mounted) setState(() => _sent = true);
    } on Object {
      if (mounted) {
        setState(() => _error = 'Could not send your suggestion. Try again.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete() async {
    if (await confirmDeletePlace(context, widget.data.title) && mounted) {
      widget.onDelete!();
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final theme = Theme.of(context);
    final url = data.externalUrl;
    final more = [
      if (widget.onVisits case final visits?)
        _MoreAction(
          key: const Key('place-visits'),
          icon: Icons.beenhere_outlined,
          label: 'Visits and photos',
          onTap: visits,
        ),
      // The rider's own copy first. What is sent to the public map comes after
      // it, so the two are not taken for each other.
      if (data.kind == MapPlaceKind.personal) ...[
        if (widget.onEdit case final edit?)
          _MoreAction(
            key: const Key('place-edit'),
            icon: Icons.edit_outlined,
            label: 'Edit place',
            onTap: edit,
          ),
        if (widget.onDelete != null)
          _MoreAction(
            key: const Key('place-delete'),
            icon: Icons.delete_outline,
            label: 'Delete place',
            onTap: _delete,
          ),
      ],
      if (widget.onSubmitPublicSuggestion != null) _buildSuggestion(theme),
      if (widget.onShareWithGroup case final share?)
        _MoreAction(
          key: const Key('place-share-group'),
          icon: Icons.groups_outlined,
          label: 'Share with group',
          onTap: share,
        ),
      if (url != null && widget.onOpenLink != null)
        _MoreAction(
          key: const Key('place-open-link'),
          icon: Icons.open_in_new,
          label: 'Open website',
          onTap: () => widget.onOpenLink!(url),
        ),
    ];
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        // Header and actions stay outside the scroll view, so neither the way
        // out nor the main action can scroll away (#592).
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 3, right: 12),
                  child: Icon(data.kind.icon, color: data.kind.colour),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        data.subtitle ?? data.kind.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _mutedText),
                      ),
                    ],
                  ),
                ),
                const SheetCloseButton(),
              ],
            ),
            if (data.statusLine case final status?) ...[
              const SizedBox(height: 8),
              Text(
                status,
                key: const Key('place-status-line'),
                style: theme.textTheme.titleSmall,
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _PlaceAction(
                    key: const Key('place-navigate'),
                    icon: widget.routeVia ? Icons.add_road : Icons.navigation,
                    label: widget.routeVia ? 'Route via' : 'Go here',
                    primary: true,
                    onPressed: widget.onNavigate,
                  ),
                ),
                if (widget.onAddStop case final addStop?) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PlaceAction(
                      key: const Key('place-add-stop'),
                      icon: Icons.add_location_alt_outlined,
                      label: 'Add stop',
                      onPressed: addStop,
                    ),
                  ),
                ],
                if (widget.onToggleSave != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PlaceAction(
                      key: const Key('place-toggle-save'),
                      icon: _saved ? Icons.bookmark : Icons.bookmark_outline,
                      label: _saved ? 'Saved' : 'Save',
                      selected: _saved,
                      onPressed: _saving ? null : _toggleSave,
                    ),
                  ),
                ],
              ],
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 8),
              Text(
                error,
                key: const Key('place-error'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            if (more.isNotEmpty)
              Flexible(
                child: SingleChildScrollView(
                  child: ExpansionTile(
                    key: const Key('place-more'),
                    tilePadding: EdgeInsets.zero,
                    shape: const Border(),
                    leading: const Icon(Icons.more_horiz),
                    title: const Text('More'),
                    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                    children: more,
                  ),
                ),
              ),
            if (data.attribution case final attribution?) ...[
              const SizedBox(height: 8),
              Text(
                attribution,
                key: const Key('place-attribution'),
                style: const TextStyle(fontSize: 12, color: _mutedText),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestion(ThemeData theme) {
    final correcting = widget.data.kind.isPublic;
    if (_sent) {
      return const ListTile(
        key: Key('place-suggestion-sent'),
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.check_circle_outline, color: Color(0xFF6ED89A)),
        title: Text('Thanks. Your suggestion is waiting for review.'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          correcting ? 'Suggest an edit' : 'Add to public map',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          correcting
              ? 'What has changed?'
              : 'Other riders will see it once it has been reviewed.',
          style: const TextStyle(color: _mutedText),
        ),
        const SizedBox(height: 8),
        if (correcting)
          Wrap(
            spacing: 8,
            children: [
              for (final report in MapPlaceReport.values)
                PlaceChoiceChip(
                  key: Key('place-report-${report.name}'),
                  label: report.label,
                  selected: _report == report,
                  onSelected: _sending
                      ? null
                      : () => setState(() => _report = report),
                ),
            ],
          ),
        // For a correction, only once there is something to send with it.
        if (!correcting || _report != null) ...[
          const SizedBox(height: 8),
          TextField(
            key: const Key('place-suggestion-note'),
            controller: _note,
            enabled: !_sending,
            maxLength: 200,
            maxLines: 2,
            minLines: 1,
            decoration: const InputDecoration(labelText: 'Note (optional)'),
          ),
          const SizedBox(height: 4),
          FilledButton.icon(
            key: const Key('place-suggestion-send'),
            onPressed: _sending ? null : _sendSuggestion,
            icon: const Icon(Icons.send_outlined),
            label: Text(correcting ? 'Send suggestion' : 'Send for review'),
          ),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

/// Asks before a personal place is deleted, in the same words everywhere.
Future<bool> confirmDeletePlace(BuildContext context, String name) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this place?'),
        content: Text(
          '“$name” will be removed from My places, with any notes on it. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm-delete-place'),
            style: FilledButton.styleFrom(
              backgroundColor: TecColors.danger,
              foregroundColor: TecColors.onDanger,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ) ??
    false;

/// A single-choice chip tall enough for a gloved thumb.
class PlaceChoiceChip extends StatelessWidget {
  const PlaceChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    avatar: icon == null
        ? null
        : Icon(icon, color: selected ? TecColors.background : null),
    label: Text(label),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
    selected: selected,
    onSelected: onSelected == null ? null : (_) => onSelected!(),
  );
}

/// Icon over label, so three 64 pt targets fit across a phone held upright.
class _PlaceAction extends StatelessWidget {
  const _PlaceAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final child = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon),
        const SizedBox(height: 2),
        FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1)),
      ],
    );
    const size = Size(0, TecSize.control);
    const padding = EdgeInsets.symmetric(horizontal: 8, vertical: 4);
    if (primary) {
      return FilledButton(
        style: FilledButton.styleFrom(minimumSize: size, padding: padding),
        onPressed: onPressed,
        child: child,
      );
    }
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: size,
        padding: padding,
        backgroundColor: selected
            ? Theme.of(context).colorScheme.secondaryContainer
            : null,
      ),
      onPressed: onPressed,
      child: child,
    );
  }
}

class _MoreAction extends StatelessWidget {
  const _MoreAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    minTileHeight: 56,
    leading: Icon(icon),
    title: Text(label),
    onTap: onTap,
  );
}
