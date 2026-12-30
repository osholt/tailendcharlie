/// Choosing one place on a plan: its start, a stop, or its destination (#847).
///
/// The same search as Home's Where to?, and under the same rule
/// (`docs/geocoder-decision.md`): results arrive when the search is submitted,
/// never as the rider types. Nominatim's usage policy forbids autocomplete
/// against the public instance, and a test fails if a keystroke ever searches.
///
/// Above and below the results it offers the rider's saved places (Home, Work
/// and their own) and the places they chose before (#937). Typing filters those
/// rows locally; that is not a search and sends nothing.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';
import '../../domain/imported_route.dart' show GeoPoint;
import '../../domain/ride_plan.dart';
import '../../services/biker_place_catalogue.dart';
import '../../services/motorcycle_discovery.dart';
import '../../services/place_memory.dart';
import '../../services/road_routing.dart';
import 'place_memory_panel.dart';

/// What a rider picked.
sealed class PlaceSearchChoice {
  const PlaceSearchChoice();
}

/// "Your location": the start that follows the rider.
final class PlaceSearchCurrentLocation extends PlaceSearchChoice {
  const PlaceSearchCurrentLocation();
}

/// A searched place.
final class PlaceSearchPlace extends PlaceSearchChoice {
  const PlaceSearchPlace(this.place);

  final RidePlanPlace place;
}

class PlaceSearchSheet extends StatefulWidget {
  const PlaceSearchSheet({
    super.key,
    required this.searchService,
    required this.title,
    this.offerCurrentLocation = false,
    this.currentLocationKnown = true,
    this.currentPoint,
    this.showPlaceMemory = true,
    this.memory,
    this.bikerPlaces,
    this.discoveries,
  });

  final DestinationSearchService searchService;
  final String title;

  /// Where the rider is, when known, so "Your location" can be saved as a place
  /// of its own (#937) and geocoding / local matches can prefer nearby places.
  final GeoPoint? currentPoint;

  /// Whether to offer saved places and history. Off when this picker is itself
  /// choosing where a saved place points, so it cannot nest.
  final bool showPlaceMemory;

  /// Injected by tests; otherwise the phone's own is opened.
  final PlaceMemory? memory;

  /// Optional pre-loaded local POI catalogues (injected by tests; otherwise
  /// loaded lazily from bundled assets on first keystroke).
  final BikerPlaceCatalogue? bikerPlaces;
  final MotorcycleDiscoveryCatalogue? discoveries;

  /// Offers "Your location" above the results, for the start row. It is
  /// offered with or without a fix: choosing it means "from wherever I am when
  /// the route is planned", which the plan surface waits for and says so.
  final bool offerCurrentLocation;
  final bool currentLocationKnown;

  static Future<PlaceSearchChoice?> show(
    BuildContext context, {
    required DestinationSearchService searchService,
    required String title,
    bool offerCurrentLocation = false,
    bool currentLocationKnown = true,
    GeoPoint? currentPoint,
    bool showPlaceMemory = true,
    PlaceMemory? memory,
    BikerPlaceCatalogue? bikerPlaces,
    MotorcycleDiscoveryCatalogue? discoveries,
  }) => showModalBottomSheet<PlaceSearchChoice>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => PlaceSearchSheet(
      searchService: searchService,
      title: title,
      offerCurrentLocation: offerCurrentLocation,
      currentLocationKnown: currentLocationKnown,
      currentPoint: currentPoint,
      showPlaceMemory: showPlaceMemory,
      memory: memory,
      bikerPlaces: bikerPlaces,
      discoveries: discoveries,
    ),
  );

  @override
  State<PlaceSearchSheet> createState() => _PlaceSearchSheetState();
}

class _PlaceSearchSheetState extends State<PlaceSearchSheet> {
  final _controller = TextEditingController();
  List<DestinationMatch>? _results;
  bool _searching = false;
  int _queryRevision = 0;
  String? _error;
  PlaceMemory? _memory;
  PlaceMemoryActions? _actions;
  bool _ownsMemory = false;
  String _typed = '';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTyped);
    if (widget.showPlaceMemory) unawaited(_openMemory());
  }

  /// Filters the saved places and history as the rider types. Local only: the
  /// search itself still waits for the rider to submit it.
  void _onTyped() {
    if (_controller.text == _typed) return;
    setState(() {
      _typed = _controller.text;
      // Invalidate in-flight results even if the rider retypes the same query.
      _queryRevision++;
      _searching = false;
      _results = null;
      _error = null;
    });
  }

  Future<void> _openMemory() async {
    final injected = widget.memory;
    final memory = injected ?? await PlaceMemory.open();
    if (!mounted) {
      if (injected == null) memory.dispose();
      return;
    }
    setState(() {
      _ownsMemory = injected == null;
      _memory = memory;
      _actions = PlaceMemoryActions(memory: memory, pickPlace: _pickPlace);
    });
  }

  /// Where a saved place should point: a search of its own, without saved
  /// places, so choosing never nests.
  Future<RidePlanPlace?> _pickPlace(String title) async {
    final here = widget.currentPoint;
    final choice = await PlaceSearchSheet.show(
      context,
      searchService: widget.searchService,
      title: title,
      offerCurrentLocation: here != null,
      currentPoint: here,
      showPlaceMemory: false,
    );
    return switch (choice) {
      PlaceSearchPlace(:final place) => place,
      PlaceSearchCurrentLocation() when here != null => RidePlanPlace(
        point: here,
        label: currentLocationPlaceLabel,
      ),
      _ => null,
    };
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onTyped)
      ..dispose();
    if (_ownsMemory) _memory?.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _controller.text.trim();
    if (query.isEmpty || _searching) return;
    final revision = _queryRevision;
    setState(() {
      _searching = true;
      _results = null;
      _error = null;
    });
    try {
      final results = await searchDestination(
        widget.searchService,
        query,
        near: widget.currentPoint,
      );
      if (!mounted || revision != _queryRevision) return;
      setState(() {
        _searching = false;
        _results = results.isEmpty ? null : results;
        _error = results.isEmpty ? 'Nothing found for “$query”.' : null;
      });
    } on Object catch (error) {
      if (!mounted || revision != _queryRevision) return;
      setState(() {
        _searching = false;
        _results = null;
        _error = error is FormatException
            ? error.message
            : 'Could not search online just now. Check your connection and '
                  'try again, or pick a saved place or biker café offline.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Container(
      height: MediaQuery.sizeOf(context).height * .85,
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              widget.title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              textAlignVertical: TextAlignVertical.center,
              key: const Key('place-search-field'),
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: 'Town, postcode, or a place',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  key: const Key('place-search-submit'),
                  tooltip: 'Search',
                  onPressed: _searching ? null : _search,
                  icon: _searching
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.arrow_forward),
                ),
              ),
            ),
          ),
          if (_error case final message?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(
                message,
                key: const Key('place-search-error'),
                style: const TextStyle(color: Color(0xFFFF8A6B), fontSize: 13),
              ),
            ),
          Expanded(
            child: ListView(
              children: [
                if (widget.offerCurrentLocation)
                  ListTile(
                    key: const Key('place-search-current-location'),
                    leading: const Icon(Icons.my_location),
                    title: const Text('Your location'),
                    subtitle: widget.currentLocationKnown
                        ? null
                        : const Text('Used as soon as your location is found'),
                    onTap: () => Navigator.of(
                      context,
                    ).pop(const PlaceSearchCurrentLocation()),
                  ),
                if (results != null)
                  for (final match in results)
                    ListTile(
                      key: Key('place-search-result-${match.label}'),
                      leading: const Icon(Icons.place_outlined),
                      title: Text(match.label),
                      onTap: () {
                        final place = RidePlanPlace.fromSearchResult(
                          label: match.label,
                          point: match.point,
                        );
                        unawaited(_memory?.remember(place));
                        Navigator.of(context).pop(PlaceSearchPlace(place));
                      },
                      trailing: _actions == null
                          ? null
                          : IconButton(
                              key: Key('place-search-save-${match.label}'),
                              tooltip: 'Save this place',
                              icon: const Icon(Icons.bookmark_add_outlined),
                              onPressed: () => unawaited(
                                _actions!.saveAs(
                                  context,
                                  RidePlanPlace.fromSearchResult(
                                    label: match.label,
                                    point: match.point,
                                  ),
                                ),
                              ),
                            ),
                    ),
                if (_actions case final actions?)
                  PlaceMemoryPanel(
                    actions: actions,
                    query: _typed,
                    keyPrefix: 'place-search',
                    onPickSaved: (saved) => Navigator.of(
                      context,
                    ).pop(PlaceSearchPlace(saved.toPlanPlace())),
                    onPickRecent: (recent) {
                      unawaited(_memory?.remember(recent.toPlanPlace()));
                      Navigator.of(
                        context,
                      ).pop(PlaceSearchPlace(recent.toPlanPlace()));
                    },
                  ),
                LocalPoiSearchPanel(
                  query: _typed,
                  keyPrefix: 'place-search',
                  near: widget.currentPoint,
                  bikerPlaces: widget.bikerPlaces,
                  discoveries: widget.discoveries,
                  actions: _actions,
                  onPickPlace: (place) {
                    unawaited(_memory?.remember(place));
                    Navigator.of(context).pop(PlaceSearchPlace(place));
                  },
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

MotorcycleDiscoveryCatalogue? _sharedDiscoveryCatalogue;
Future<MotorcycleDiscoveryCatalogue>? _loadingDiscoveryCatalogue;

/// The bundled discovery catalogue, loaded once and shared across search
/// sheets so typing never re-parses the asset.
Future<MotorcycleDiscoveryCatalogue> sharedDiscoveryCatalogue() async {
  if (_sharedDiscoveryCatalogue case final catalogue?) return catalogue;
  try {
    return _sharedDiscoveryCatalogue = await (_loadingDiscoveryCatalogue ??=
        MotorcycleDiscoveryCatalogue.loadAsset());
  } finally {
    _loadingDiscoveryCatalogue = null;
  }
}

@visibleForTesting
void debugSetSharedDiscoveryCatalogue(MotorcycleDiscoveryCatalogue? catalogue) {
  _sharedDiscoveryCatalogue = catalogue;
  _loadingDiscoveryCatalogue = null;
}

/// Instant local matching over bundled passes and biking roads.
///
/// Reviewed items ([DiscoveryResearchStatus.researched]) always rank ahead of
/// unreviewed entries, then by name match quality and proximity to [near].
List<MotorcycleDiscoveryFeature> searchDiscoveryCatalogue(
  MotorcycleDiscoveryCatalogue catalogue,
  String query, {
  int limit = 5,
  GeoPoint? near,
}) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty || limit <= 0 || catalogue.features.isEmpty) {
    return const [];
  }
  final tokens = normalized
      .split(RegExp(r'\s+'))
      .where((token) => token.isNotEmpty)
      .toList(growable: false);
  if (tokens.isEmpty) return const [];

  final scored =
      <
        ({
          MotorcycleDiscoveryFeature feature,
          int reviewedRank,
          int matchTier,
          double distance,
        })
      >[];
  for (final feature in catalogue.features) {
    final nameLower = feature.name.toLowerCase();
    final categoryLower = feature.category.label.toLowerCase();
    final noteLower = (feature.riderNote ?? '').toLowerCase();
    final haystack = '$nameLower $categoryLower $noteLower';
    if (!tokens.every(haystack.contains)) continue;

    final int matchTier;
    if (nameLower.startsWith(normalized)) {
      matchTier = 0;
    } else if (nameLower.contains(normalized)) {
      matchTier = 1;
    } else if (tokens.every(nameLower.contains)) {
      matchTier = 2;
    } else {
      matchTier = 3;
    }
    scored.add((
      feature: feature,
      reviewedRank: feature.researchStatus.isVerified ? 0 : 1,
      matchTier: matchTier,
      distance: near == null
          ? 0.0
          : _localPoiDistanceMeters(near, feature.anchor),
    ));
  }

  scored.sort((first, second) {
    final byReviewed = first.reviewedRank.compareTo(second.reviewedRank);
    if (byReviewed != 0) return byReviewed;
    final byTier = first.matchTier.compareTo(second.matchTier);
    if (byTier != 0) return byTier;
    if (near != null) {
      final byDistance = first.distance.compareTo(second.distance);
      if (byDistance != 0) return byDistance;
    }
    return first.feature.name.toLowerCase().compareTo(
      second.feature.name.toLowerCase(),
    );
  });
  return scored
      .take(limit)
      .map((entry) => entry.feature)
      .toList(growable: false);
}

double _localPoiDistanceMeters(GeoPoint first, GeoPoint second) {
  const earthRadius = 6371000.0;
  final lat1 = first.latitude * math.pi / 180;
  final lat2 = second.latitude * math.pi / 180;
  final dLat = lat2 - lat1;
  final dLon = (second.longitude - first.longitude) * math.pi / 180;
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1) * math.cos(lat2) * math.sin(dLon / 2) * math.sin(dLon / 2);
  return 2 * earthRadius * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

/// Instant zero-network local matching sections for **Biker Cafés** and
/// **Passes & Biking Roads**, shared by Home's search and the plan's place
/// picker. Runs purely against bundled catalogues on the phone.
class LocalPoiSearchPanel extends StatefulWidget {
  const LocalPoiSearchPanel({
    super.key,
    required this.query,
    required this.keyPrefix,
    required this.onPickPlace,
    this.near,
    this.bikerPlaces,
    this.discoveries,
    this.actions,
  });

  final String query;
  final String keyPrefix;
  final ValueChanged<RidePlanPlace> onPickPlace;
  final GeoPoint? near;
  final BikerPlaceCatalogue? bikerPlaces;
  final MotorcycleDiscoveryCatalogue? discoveries;
  final PlaceMemoryActions? actions;

  @override
  State<LocalPoiSearchPanel> createState() => _LocalPoiSearchPanelState();
}

class _LocalPoiSearchPanelState extends State<LocalPoiSearchPanel> {
  BikerPlaceCatalogue? _bikerPlaces;
  MotorcycleDiscoveryCatalogue? _discoveries;
  bool _loadingStarted = false;

  BikerPlaceCatalogue? get _effectiveBikerPlaces =>
      widget.bikerPlaces ?? _bikerPlaces ?? BikerPlaceCatalogue.cached;

  MotorcycleDiscoveryCatalogue? get _effectiveDiscoveries =>
      widget.discoveries ?? _discoveries ?? _sharedDiscoveryCatalogue;

  @override
  void initState() {
    super.initState();
    _maybeLoadCatalogues();
  }

  @override
  void didUpdateWidget(LocalPoiSearchPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    _maybeLoadCatalogues();
  }

  void _maybeLoadCatalogues() {
    if (widget.query.trim().length < 2) return;
    if (_loadingStarted) return;
    if (_effectiveBikerPlaces != null && _effectiveDiscoveries != null) return;
    _loadingStarted = true;
    if (_effectiveBikerPlaces == null) {
      unawaited(
        BikerPlaceCatalogue.shared()
            .then((catalogue) {
              if (mounted) setState(() => _bikerPlaces = catalogue);
            })
            .catchError((Object _) {
              if (mounted) {
                setState(() => _bikerPlaces = BikerPlaceCatalogue.empty);
              }
            }),
      );
    }
    if (_effectiveDiscoveries == null) {
      unawaited(
        sharedDiscoveryCatalogue()
            .then((catalogue) {
              if (mounted) setState(() => _discoveries = catalogue);
            })
            .catchError((Object _) {
              if (mounted) {
                setState(
                  () => _discoveries = const MotorcycleDiscoveryCatalogue([]),
                );
              }
            }),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = widget.query.trim();
    if (trimmed.length < 2) return const SizedBox.shrink();

    final cafes =
        _effectiveBikerPlaces?.search(trimmed, limit: 5, near: widget.near) ??
        const <BikerPlace>[];
    final roads = _effectiveDiscoveries == null
        ? const <MotorcycleDiscoveryFeature>[]
        : searchDiscoveryCatalogue(
            _effectiveDiscoveries!,
            trimmed,
            limit: 5,
            near: widget.near,
          );
    if (cafes.isEmpty && roads.isEmpty) return const SizedBox.shrink();

    const muted = TextStyle(color: TecColors.textMuted);
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Text(
        text,
        style: const TextStyle(
          color: TecColors.textMuted,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    RidePlanPlace placeFromCafe(BikerPlace cafe) => RidePlanPlace(
      point: cafe.point,
      label: cafe.name,
      description: cafe.address.isEmpty ? cafe.source : cafe.address,
      symbol: 'Restaurant',
    );

    RidePlanPlace placeFromDiscovery(MotorcycleDiscoveryFeature feature) =>
        RidePlanPlace(
          point: feature.anchor,
          label: feature.name,
          description: feature.category.label,
          symbol: 'Scenic Area',
        );

    return Column(
      key: Key('${widget.keyPrefix}-local-pois'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cafes.isNotEmpty) ...[
          heading('Biker cafés'),
          for (final cafe in cafes)
            ListTile(
              key: Key('${widget.keyPrefix}-local-cafe-${cafe.id}'),
              leading: const Icon(
                Icons.local_cafe_outlined,
                color: Color(0xFFF97316),
              ),
              title: Text(cafe.name),
              subtitle: cafe.address.isEmpty
                  ? null
                  : Text(
                      cafe.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
              onTap: () => widget.onPickPlace(placeFromCafe(cafe)),
              trailing: widget.actions == null
                  ? null
                  : IconButton(
                      tooltip: 'Save ${cafe.name}',
                      icon: const Icon(Icons.bookmark_add_outlined),
                      onPressed: () => unawaited(
                        widget.actions!.saveAs(context, placeFromCafe(cafe)),
                      ),
                    ),
            ),
        ],
        if (roads.isNotEmpty) ...[
          heading('Passes and biking roads'),
          for (final feature in roads)
            ListTile(
              key: Key('${widget.keyPrefix}-local-discovery-${feature.id}'),
              leading: Icon(
                feature.category == MotorcycleDiscoveryCategory.mountainPass
                    ? Icons.terrain_outlined
                    : Icons.route_outlined,
                color: const Color(0xFF8CD98C),
              ),
              title: Text(feature.name),
              subtitle: Text(
                feature.researchStatus.isVerified
                    ? '${feature.category.label} · Reviewed'
                    : feature.category.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: muted,
              ),
              onTap: () => widget.onPickPlace(placeFromDiscovery(feature)),
              trailing: widget.actions == null
                  ? null
                  : IconButton(
                      tooltip: 'Save ${feature.name}',
                      icon: const Icon(Icons.bookmark_add_outlined),
                      onPressed: () => unawaited(
                        widget.actions!.saveAs(
                          context,
                          placeFromDiscovery(feature),
                        ),
                      ),
                    ),
            ),
        ],
      ],
    );
  }
}
