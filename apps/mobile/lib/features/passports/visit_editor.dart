import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/tec_theme.dart';
import '../../data/passport_store.dart';
import '../../domain/ride_passport.dart';
import '../../services/biker_place_catalogue.dart';

String displayDay(BuildContext context, String day) =>
    MaterialLocalizations.of(context).formatShortDate(DateTime.parse(day));

IconData stopIcon(BikerPlace place) => switch (place.category) {
  'pass' => Icons.landscape_outlined,
  'start' => Icons.groups_outlined,
  'cafe' => Icons.local_cafe_outlined,
  _ => Icons.bookmark_outline,
};

Future<bool> confirmRemoval(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ) ??
    false;

/// Entry point from both map pins and the passport list. A stamp belongs to a
/// place, so riders can correct a visit once even if several lists share it.
Future<void> visitHistory(
  BuildContext context,
  PassportStore store,
  BikerPlace place, {
  RidePassport? passport,
}) => openVisitJournal(
  context,
  store,
  place.id,
  place: place,
  passport: passport,
);

Future<void> openVisitJournal(
  BuildContext context,
  PassportStore store,
  String placeId, {
  BikerPlace? place,
  RidePassport? passport,
}) async {
  final name = place?.name ?? 'Removed place';
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => StatefulBuilder(
      builder: (context, redraw) {
        final days = store.visits[placeId] ?? const <String>[];
        final until = passport?.end;
        Future<void> edit([String? day]) async {
          try {
            final saved = day == null ? null : await store.entry(placeId, day);
            if (!context.mounted) return;
            await Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (_) => _VisitEditor(
                  store: store,
                  placeId: placeId,
                  name: name,
                  day: day,
                  note: saved?.note ?? '',
                  photo: saved?.photo,
                  passport: passport,
                ),
              ),
            );
            if (context.mounted) {
              if (place == null && !store.visits.containsKey(placeId)) {
                Navigator.pop(context);
              } else {
                redraw(() {});
              }
            }
          } catch (_) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Could not open this visit.')),
              );
            }
          }
        }

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            shrinkWrap: true,
            children: [
              Text(name, style: Theme.of(context).textTheme.titleLarge),
              if (place != null && place.address.isNotEmpty)
                Text(place.address),
              const SizedBox(height: 14),
              if (until != null)
                Text(
                  'Only visits ${passport?.start == null ? '' : 'from ${displayDay(context, passport!.start!)} '}through ${displayDay(context, until)} count towards ${passport!.name}.',
                ),
              const Text(
                'Visits, photos and comments stay on this phone.',
                style: TextStyle(color: TecColors.textMuted),
              ),
              const SizedBox(height: 14),
              if (place != null)
                FilledButton.icon(
                  key: const Key('passport-log'),
                  onPressed: () => edit(),
                  icon: const Icon(Icons.add_task),
                  label: const Text('Log a visit'),
                ),
              for (final day in days)
                ListTile(
                  onTap: () => edit(day),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.check_circle, color: TecColors.ok),
                  title: Text(displayDay(context, day)),
                  subtitle: passport != null && !passport.includes(day)
                      ? const Text('Outside this passport’s dates')
                      : null,
                  trailing: const Icon(Icons.chevron_right),
                ),
              if (place != null && !place.archived)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Skip in ride suggestions'),
                  value: store.excluded.contains(placeId),
                  onChanged: (value) async {
                    try {
                      await store.exclude(placeId, value);
                      if (context.mounted) redraw(() {});
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Could not save this preference.'),
                          ),
                        );
                      }
                    }
                  },
                ),
            ],
          ),
        );
      },
    ),
  );
}

class _VisitEditor extends StatefulWidget {
  const _VisitEditor({
    required this.store,
    required this.placeId,
    required this.name,
    required this.day,
    required this.note,
    required this.photo,
    this.passport,
  });
  final PassportStore store;
  final String placeId;
  final String name;
  final String? day;
  final String note;
  final Uint8List? photo;
  final RidePassport? passport;
  @override
  State<_VisitEditor> createState() => _VisitEditorState();
}

class _VisitEditorState extends State<_VisitEditor> {
  late final note = TextEditingController(text: widget.note);
  late DateTime date = widget.day == null
      ? DateUtils.dateOnly(DateTime.now())
      : DateTime.parse(widget.day!);
  late Uint8List? photo = widget.photo;
  bool busy = false;
  String? error;
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> _photo() async {
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 82,
        requestFullMetadata: false,
      );
      if (file == null) return;
      // Keep the entire SQLite row small enough for Android cursor windows.
      if (await file.length() > 1536 * 1024) {
        error = 'Choose a smaller photo (up to 1.5 MB).';
        return;
      }
      final bytes = await file.readAsBytes();
      if (mounted) photo = bytes;
    } catch (_) {
      error = 'Could not open the photo. Choose another or save without it.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _save({bool remove = false}) async {
    if (remove &&
        !await confirmRemoval(
          context,
          'Delete visit?',
          'The stamp, comment and attached photo will be removed from all passports.',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (remove) {
        await widget.store.removeVisit(widget.placeId, widget.day!);
      } else {
        await widget.store.stamp(
          widget.placeId,
          date,
          note.text,
          photo,
          original: widget.day,
        );
      }
      if (mounted) Navigator.pop(context);
    } on ArgumentError catch (e) {
      if (mounted) {
        setState(() {
          error = e.message.toString();
          busy = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Could not save this change. Please try again.';
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final day = visitDay(date);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.day == null ? 'Log a visit' : 'Your visit'),
      ),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(20),
          children: [
            Text(widget.name, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined),
              title: Text(displayDay(context, day)),
              trailing: const Icon(Icons.edit_outlined),
              onTap: busy
                  ? null
                  : () async {
                      final next = await showDatePicker(
                        context: context,
                        initialDate: date,
                        firstDate: DateTime(1900),
                        lastDate: DateTime.now(),
                      );
                      if (next != null && mounted) {
                        setState(() {
                          date = next;
                          error = null;
                        });
                      }
                    },
            ),
            if (widget.passport?.includes(day) == false)
              const Text(
                'This date is outside the challenge. It will only count in your other eligible passports.',
                style: TextStyle(color: TecColors.caution),
              ),
            const SizedBox(height: 16),
            TextField(
              controller: note,
              minLines: 2,
              maxLines: 5,
              maxLength: 600,
              decoration: const InputDecoration(
                labelText: 'Private comment',
                hintText: 'Worth another visit?',
              ),
            ),
            if (photo case final bytes?) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.memory(
                  bytes,
                  height: 250,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) =>
                      const Text('This photo could not be displayed.'),
                ),
              ),
              TextButton(
                onPressed: busy ? null : () => setState(() => photo = null),
                child: const Text('Remove photo'),
              ),
            ],
            OutlinedButton.icon(
              onPressed: busy ? null : _photo,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(photo == null ? 'Add photo' : 'Replace photo'),
            ),
            if (error != null)
              Text(error!, style: const TextStyle(color: TecColors.dangerText)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: busy ? null : () => _save(),
              child: const Text('Save visit'),
            ),
            if (widget.day != null)
              TextButton(
                onPressed: busy ? null : () => _save(remove: true),
                child: const Text(
                  'Delete visit',
                  style: TextStyle(color: TecColors.dangerText),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
