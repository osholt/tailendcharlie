import '../../data/passport_store.dart';
import '../../data/personal_poi_store.dart';
import '../../domain/imported_route.dart';
import '../../domain/ride_passport.dart';
import '../../services/biker_place_catalogue.dart';
import '../../services/motorcycle_discovery.dart';

BikerPlace personalStop(PersonalPoi poi) => BikerPlace(
  id: poi.sourceNamespace == 'biker_cafe' && poi.sourceId != null
      ? poi.sourceId!
      : 'personal:${poi.id}',
  name: poi.name,
  address: poi.collection ?? '',
  source: 'My places',
  point: GeoPoint(latitude: poi.latitude, longitude: poi.longitude),
  category: 'personal',
);

BikerPlace passStop(MotorcycleDiscoveryFeature pass) => BikerPlace(
  id: 'pass:${pass.sourceFeatureId ?? pass.id}',
  name: pass.name,
  address: 'Mountain pass',
  source: pass.sourceName,
  point: pass.anchor,
  category: 'pass',
  sourceUrl: pass.sourceUrl,
);

/// Each list references the same stop IDs that feed the map. An edited or
/// deleted personal place never leaves a stale copy of its coordinates here.
class PassportCatalogue {
  PassportCatalogue({
    required this.store,
    required BikerPlaceCatalogue everyday,
    required BikerPlaceCatalogue archive,
    required MotorcycleDiscoveryCatalogue discovery,
    required List<PersonalPoi> personal,
  }) {
    final cafes = everyday.places.where((p) => p.isCafe && !p.archived);
    final passes = discovery.features
        .where((f) => f.category == MotorcycleDiscoveryCategory.mountainPass)
        .map(passStop);
    // Saved copies from earlier builds keep the event source ID. They must
    // never slip back into ride recommendations via a personal passport.
    final historic = archive.places.map((place) => place.id).toSet()
      ..removeAll(everyday.places.map((place) => place.id));
    final saved = personal
        .where((p) => p.kind == PersonalPoiKind.custom)
        .map(personalStop)
        .where((place) => !historic.contains(place.id));
    places = {
      for (final p in [...everyday.places, ...passes, ...saved])
        if (!p.archived) p.id: p,
    };
    builtIns = [
      RidePassport(id: 'cafes', name: 'Café stops', stops: cafes),
      RidePassport(id: 'passes', name: 'Mountain passes', stops: passes),
      RidePassport(id: 'saved', name: 'Visit my saved places', stops: saved),
      RidePassport(
        id: 'summer-27',
        name: 'TEC summer café challenge',
        stops: cafes,
        start: '2027-06-01',
        end: '2027-08-31',
      ),
      RidePassport(
        id: 'brew-26',
        name: 'Bike + Brew 2026',
        stops: archive.places,
        archive: true,
        start: '2026-04-01',
        end: '2026-09-30',
      ),
    ];
  }

  final PassportStore store;
  late final Map<String, BikerPlace> places;
  late final List<RidePassport> builtIns;

  List<String> get removed {
    final known = {
      ...places.keys,
      for (final p in builtIns)
        for (final stop in p.stops) stop.id,
    };
    return store.visits.keys.where((id) => !known.contains(id)).toList();
  }

  List<RidePassport> get all => [...store.customPassports(places), ...builtIns];
}
