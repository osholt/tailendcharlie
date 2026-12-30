/// Conservative routing classes. A class combines engine size and licence
/// assumptions, so a restriction here is a planning rule for this profile.
enum BikeDisplacementClass {
  moped50('50cc / <=4 kW moped', '50cc moped'),
  light125('51–125cc (A1 / CBT / 原付二種)', '51–125cc'),
  mid250('126–250cc (Taiwan White-plate)', '126–250cc'),
  standard('Over 250cc — standard motorcycle', 'over 250cc'),
  large400Plus('400cc+ touring / highway', '400cc+');

  const BikeDisplacementClass(this.label, this.shortLabel);

  final String label;
  final String shortLabel;

  static BikeDisplacementClass? fromName(Object? name) =>
      values.where((value) => value.name == name).firstOrNull;
}

enum BikeEmissionBadge {
  unspecified('Unspecified'),
  zeroEmission('Electric / Zero'),
  euro5Plus("Euro 5+ / Crit'Air 1 / DGT C"),
  euro4("Euro 4 / Crit'Air 1 / DGT C"),
  euro3("Euro 3 / Crit'Air 2 / DGT C"),
  preEuro3('Pre-Euro 3 / older');

  const BikeEmissionBadge(this.label);

  final String label;
}

/// Surface and road width preferences never confer permission to use a road.
enum RoadSuitabilityPreference {
  mainPavedRoads('Main paved roads — avoid narrow lanes, alleys & dirt'),
  twistyBRoads('Twisty B-roads — paved touring, avoid farm tracks'),
  narrowLanesOk('Narrow country lanes OK'),
  gravelAdventureOk('Gravel & adventure tracks OK');

  const RoadSuitabilityPreference(this.label);

  final String label;

  static RoadSuitabilityPreference fromName(Object? name) =>
      values.where((value) => value.name == name).firstOrNull ?? twistyBRoads;
}

final class BikeProfile {
  const BikeProfile({
    this.displacementClass = BikeDisplacementClass.standard,
    this.emissionBadge = BikeEmissionBadge.unspecified,
    this.stationaryNoiseDb,
    this.roadSuitability = RoadSuitabilityPreference.twistyBRoads,
    this.stayOnMainUrbanRoads = false,
  });

  final BikeDisplacementClass displacementClass;
  final BikeEmissionBadge emissionBadge;

  /// Stationary noise, in dB(A), from registration field U.1.
  final int? stationaryNoiseDb;
  final RoadSuitabilityPreference roadSuitability;
  final bool stayOnMainUrbanRoads;

  bool mustAvoidMotorwaysInCountry(String? countryCode) {
    final code = countryCode?.trim().toUpperCase();
    return code == 'KR' ||
        switch (displacementClass) {
          BikeDisplacementClass.moped50 ||
          BikeDisplacementClass.light125 => true,
          BikeDisplacementClass.mid250 => code == 'TW' || code == 'PH',
          BikeDisplacementClass.standard => code == 'PH',
          BikeDisplacementClass.large400Plus => false,
        };
  }

  bool get exceedsTirolNoiseLimit => (stationaryNoiseDb ?? 0) > 95;

  bool get isLikelyRestrictedInLowEmissionZones =>
      emissionBadge == BikeEmissionBadge.preEuro3 ||
      emissionBadge == BikeEmissionBadge.euro3;

  bool requiresTwoStageTurnsIn(String? countryCode) =>
      switch (countryCode?.trim().toUpperCase()) {
        'JP' => displacementClass == BikeDisplacementClass.moped50,
        'TW' =>
          displacementClass == BikeDisplacementClass.moped50 ||
              displacementClass == BikeDisplacementClass.light125 ||
              displacementClass == BikeDisplacementClass.mid250,
        _ => false,
      };

  static bool validNoise(int? value) =>
      value != null && value >= 60 && value <= 130;

  Map<String, Object?> toJson() => {
    'displacementClass': displacementClass.name,
    'emissionBadge': emissionBadge.name,
    'stationaryNoiseDb': stationaryNoiseDb,
    'roadSuitability': roadSuitability.name,
    'stayOnMainUrbanRoads': stayOnMainUrbanRoads,
  };

  factory BikeProfile.fromJson(Map<String, Object?> json) {
    final noise = json['stationaryNoiseDb'];
    return BikeProfile(
      displacementClass:
          BikeDisplacementClass.fromName(json['displacementClass']) ??
          BikeDisplacementClass.standard,
      emissionBadge:
          BikeEmissionBadge.values
              .where((badge) => badge.name == json['emissionBadge'])
              .firstOrNull ??
          BikeEmissionBadge.unspecified,
      stationaryNoiseDb: noise is int && validNoise(noise) ? noise : null,
      roadSuitability: RoadSuitabilityPreference.fromName(
        json['roadSuitability'],
      ),
      stayOnMainUrbanRoads: json['stayOnMainUrbanRoads'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BikeProfile &&
      other.displacementClass == displacementClass &&
      other.emissionBadge == emissionBadge &&
      other.stationaryNoiseDb == stationaryNoiseDb &&
      other.roadSuitability == roadSuitability &&
      other.stayOnMainUrbanRoads == stayOnMainUrbanRoads;

  @override
  int get hashCode => Object.hash(
    displacementClass,
    emissionBadge,
    stationaryNoiseDb,
    roadSuitability,
    stayOnMainUrbanRoads,
  );
}
