import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../../app/tec_theme.dart';
import '../../data/passport_store.dart';
import '../../domain/distance_unit.dart';
import '../../domain/imported_route.dart';
import '../../domain/ride_passport.dart';
import '../../services/biker_place_catalogue.dart';
import '../../services/measurement_formatter.dart';
import 'passport_catalogue.dart';
import 'visit_editor.dart';

typedef PassportChoice = ({RidePassport passport, BikerPlace? destination});

String _dates(BuildContext context, RidePassport p) {
  final today = visitDay(DateTime.now());
  final status = p.ended(today)
      ? 'Ended'
      : !p.includes(today)
      ? 'Upcoming'
      : '';
  final dates = [
    if (p.start != null) displayDay(context, p.start!),
    if (p.end != null) displayDay(context, p.end!) else 'No end date',
  ].join(' – ');
  return status.isEmpty ? dates : '$status · $dates';
}

class PassportScreen extends StatefulWidget {
  const PassportScreen({
    super.key,
    required this.catalogue,
    this.origin,
    this.initial,
    required this.unit,
  });
  final PassportCatalogue catalogue;
  final GeoPoint? origin;
  final DistanceUnit unit;
  final String? initial;
  @override
  State<PassportScreen> createState() => _PassportScreenState();
}

class _PassportScreenState extends State<PassportScreen> {
  late String? selected = widget.initial;
  PassportStore get store => widget.catalogue.store;
  bool remaining = false;
  String filter = '';
  bool saving = false;
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void _open(String? id) => setState(() {
    selected = id;
    search.clear();
    remaining = false;
    filter = '';
  });

  Future<void> _save(Future<void> Function() write) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await write();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save your changes. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _edit([RidePassport? old]) async {
    final result = await Navigator.push<RidePassport>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            _PassportEditor(original: old, catalogue: widget.catalogue),
      ),
    );
    if (result == null || !mounted) return;
    await _save(() async {
      await store.savePassport(
        result,
        join:
            !result.ended(visitDay(DateTime.now())) &&
            (old == null || store.joined.contains(old.id)),
      );
      if (mounted) _open(result.id);
    });
  }

  Widget _card(RidePassport p) {
    final joined = store.joined.contains(p.id);
    final count = p.completed(store.visits);
    return ListTile(
      key: ValueKey('passport-${p.id}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Icon(
        p.archive
            ? Icons.history
            : joined
            ? Icons.bookmark
            : Icons.bookmark_border,
        color: joined ? TecColors.brand : TecColors.textMuted,
        semanticLabel: p.archive
            ? null
            : joined
            ? 'Joined'
            : 'Not joined',
      ),
      title: Text(p.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_dates(context, p)),
          const SizedBox(height: 8),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: p.stops.isEmpty ? 0 : count / p.stops.length,
              color: TecColors.ok,
              backgroundColor: TecColors.surface3,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 5),
          Text(p.progress(store.visits)),
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _open(p.id),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 22, 16, 4),
    child: Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    ),
  );

  Widget _list(List<RidePassport> all) {
    bool isMine(RidePassport p) => store.joined.contains(p.id) || p.custom;
    final mine = all.where(isMine);
    final challenges = all.where(
      (p) => !p.archive && !isMine(p) && p.stops.isNotEmpty,
    );
    return ListView(
      children: [
        if (mine.isNotEmpty) ...[_section('My passports'), ...mine.map(_card)],
        if (store.joined.isNotEmpty || store.suggest)
          SwitchListTile(
            key: const Key('passport-suggestions'),
            title: const Text('Suggest a ride on opening'),
            subtitle: const Text(
              'When parked, send your location and an unvisited stop to the route planner for a time and distance estimate.',
            ),
            value: store.suggest,
            onChanged: saving
                ? null
                : (v) => _save(() => store.setSuggestions(v)),
          ),
        if (challenges.isNotEmpty) ...[
          _section('Challenges'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Join on this phone. Check venues are open before you ride.',
            ),
          ),
          ...challenges.map(_card),
        ],
        if (widget.catalogue.removed.isNotEmpty) ...[
          _section('Visits to removed places'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'These places have left your lists. Open a visit to view or delete your notes and photos.',
            ),
          ),
          for (final id in widget.catalogue.removed)
            ListTile(
              title: const Text('Removed place'),
              subtitle: Text(displayDay(context, store.visits[id]!.first)),
              onTap: () async {
                await openVisitJournal(context, store, id);
                if (mounted) setState(() {});
              },
            ),
        ],
        _section('Bike + Brew'),
        ListTile(
          title: const Text('Bike + Brew 2027'),
          subtitle: const Text(
            'Dates and stops to be confirmed. Check registration with Make Your Mark.',
          ),
          trailing: const Icon(Icons.open_in_new),
          onTap: () async {
            try {
              if (await launchUrl(
                Uri.parse('https://makeyourmark.co.uk/passport/'),
                mode: LaunchMode.externalApplication,
              )) {
                return;
              }
            } catch (_) {
              /* Keep the organiser address available offline. */
            }
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Visit makeyourmark.co.uk/passport/ for event details.',
                  ),
                ),
              );
            }
          },
        ),
        ...all.where((p) => p.archive).map(_card),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: Text(
            'Some 2026 venues have closed. Your stamps stay private. Register separately with the organiser.',
            style: TextStyle(color: TecColors.textMuted),
          ),
        ),
      ],
    );
  }

  Widget _details(RidePassport p) {
    final origin = widget.origin;
    final joined = store.joined.contains(p.id);
    final ended = p.ended(visitDay(DateTime.now()));
    final visible = p.stops
        .where(
          (place) =>
              (!remaining || p.lastVisit(store.visits, place.id) == null) &&
              '${place.name} ${place.address}'.toLowerCase().contains(filter),
        )
        .toList();
    double distance(BikerPlace stop) => stop.distanceFrom(origin!);
    visible.sort(
      (a, b) => origin == null
          ? a.name.compareTo(b.name)
          : distance(a).compareTo(distance(b)),
    );
    return ListView.builder(
      key: ValueKey('passport-details-${p.id}'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      itemCount: 1 + visible.length,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                p.progress(store.visits),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text(_dates(context, p)),
              if (p.archive)
                const Text(
                  'Archived venues may have closed. These stops are never suggested.',
                  style: TextStyle(color: TecColors.caution),
                ),
              if (p.id == 'saved' && p.stops.isEmpty)
                const Text(
                  'Save a pin on the map or add a stop in My places. Home and work stay off this list.',
                ),
              if (p.id == 'passes')
                const Text(
                  'Check seasonal closures and access before you ride.',
                ),
              const SizedBox(height: 12),
              if (!ended || joined)
                FilledButton.tonalIcon(
                  onPressed: saving || (!joined && p.stops.isEmpty)
                      ? null
                      : () => _save(() => store.setJoined(p, join: !joined)),
                  icon: Icon(
                    joined
                        ? Icons.bookmark_remove_outlined
                        : Icons.bookmark_add_outlined,
                  ),
                  label: Text(joined ? 'Leave passport' : 'Join passport'),
                ),
              if (p.stops.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context, (
                    passport: p,
                    destination: null as BikerPlace?,
                  )),
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Show on map'),
                ),
              if (p.custom)
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: saving ? null : () => _edit(p),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit passport'),
                    ),
                    IconButton(
                      tooltip: 'Delete passport',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: saving
                          ? null
                          : () async {
                              if (await confirmRemoval(
                                    context,
                                    'Delete passport?',
                                    'Your visits and photos will stay in the journal.',
                                  ) &&
                                  mounted) {
                                await _save(() async {
                                  await store.removePassport(p.id);
                                  if (mounted) _open(null);
                                });
                              }
                            },
                    ),
                  ],
                ),
              const SizedBox(height: 12),
              TextField(
                controller: search,
                decoration: const InputDecoration(
                  labelText: 'Find a stop',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (s) =>
                    setState(() => filter = s.trim().toLowerCase()),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Only unvisited (${p.stops.length - p.completed(store.visits)})',
                ),
                value: remaining,
                onChanged: (v) => setState(() => remaining = v),
              ),
              if (origin != null)
                const Text(
                  'Distances are straight line. Tap a stop to log a visit.',
                  style: TextStyle(color: TecColors.textMuted),
                ),
              if (visible.isEmpty && p.stops.isNotEmpty)
                Text(
                  remaining && filter.isEmpty
                      ? 'Every stop visited.'
                      : 'No matching stops.',
                ),
            ],
          );
        }
        final stop = visible[index - 1];
        final last = p.lastVisit(store.visits, stop.id);
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            last == null ? stopIcon(stop) : Icons.check_circle,
            color: last == null ? TecColors.caution : TecColors.ok,
          ),
          title: Text(stop.name),
          subtitle: Text(
            [
              if (last != null) 'Visited ${displayDay(context, last)}',
              if (origin != null)
                MeasurementFormatter(widget.unit).distance(distance(stop)),
              if (stop.address.isNotEmpty) stop.address,
            ].join(' · '),
          ),
          onTap: () async {
            await visitHistory(context, store, stop, passport: p);
            if (mounted) setState(() {});
          },
          trailing: p.archive
              ? null
              : IconButton(
                  icon: const Icon(Icons.directions_outlined),
                  tooltip: 'Plan a ride to ${stop.name}',
                  onPressed: () => Navigator.pop(context, (
                    passport: p,
                    destination: stop as BikerPlace?,
                  )),
                ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.catalogue.all;
    final p = all.where((p) => p.id == selected).firstOrNull;
    return PopScope<PassportChoice>(
      canPop: p == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _open(null);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(p?.name ?? 'Passports'),
          actions: [
            if (p == null)
              IconButton(
                tooltip: 'New passport',
                onPressed: saving ? null : () => _edit(),
                icon: const Icon(Icons.add),
              ),
          ],
          leading: p == null ? null : BackButton(onPressed: () => _open(null)),
        ),
        body: SafeArea(child: p == null ? _list(all) : _details(p)),
      ),
    );
  }
}

class _PassportEditor extends StatefulWidget {
  const _PassportEditor({required this.original, required this.catalogue});
  final RidePassport? original;
  final PassportCatalogue catalogue;
  @override
  State<_PassportEditor> createState() => _PassportEditorState();
}

class _PassportEditorState extends State<_PassportEditor> {
  late final name = TextEditingController(text: widget.original?.name);
  final search = TextEditingController();
  late String? start = widget.original?.start;
  late String? end = widget.original?.end;
  late final selected = {
    for (final p in widget.original?.stops ?? const <BikerPlace>[]) p.id,
  };
  String filter = '';
  @override
  void dispose() {
    name.dispose();
    search.dispose();
    super.dispose();
  }

  Future<void> _dates() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: start != null && end != null
          ? DateTimeRange(
              start: DateTime.parse(start!),
              end: DateTime.parse(end!),
            )
          : null,
    );
    if (range != null && mounted) {
      setState(() {
        start = visitDay(range.start);
        end = visitDay(range.end);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final choices =
        widget.catalogue.places.values
            .where(
              (p) => '${p.name} ${p.address}'.toLowerCase().contains(filter),
            )
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.original == null ? 'New passport' : 'Edit passport'),
      ),
      body: SafeArea(
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: choices.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(
                      labelText: 'Passport name',
                    ),
                    maxLength: 60,
                    onChanged: (_) => setState(() {}),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    onTap: _dates,
                    leading: const Icon(Icons.date_range_outlined),
                    title: Text(
                      start == null
                          ? 'No end date'
                          : '${displayDay(context, start!)} – ${displayDay(context, end!)}',
                    ),
                    subtitle: const Text('Choose event dates'),
                    trailing: start == null
                        ? null
                        : IconButton(
                            tooltip: 'Clear dates',
                            onPressed: () => setState(() {
                              start = null;
                              end = null;
                            }),
                            icon: const Icon(Icons.close),
                          ),
                  ),
                  const Text(
                    'Choose places below. Save a pin on the map first to include your own stops.',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: search,
                    decoration: const InputDecoration(
                      labelText: 'Search places',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (s) =>
                        setState(() => filter = s.trim().toLowerCase()),
                  ),
                ],
              );
            }
            final p = choices[i - 1];
            return CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(p.name),
              subtitle: Text(p.address.isEmpty ? p.source : p.address),
              value: selected.contains(p.id),
              onChanged: (v) => setState(() {
                if (v == true) {
                  selected.add(p.id);
                } else {
                  selected.remove(p.id);
                }
              }),
            );
          },
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: name.text.trim().isEmpty || selected.isEmpty
                ? null
                : () => Navigator.pop(
                    context,
                    RidePassport(
                      id: widget.original?.id ?? const Uuid().v4(),
                      name: name.text.trim(),
                      custom: true,
                      start: start,
                      end: end,
                      stops: selected.map((id) => widget.catalogue.places[id]!),
                    ),
                  ),
            child: Text('Save passport (${selected.length})'),
          ),
        ),
      ),
    );
  }
}
