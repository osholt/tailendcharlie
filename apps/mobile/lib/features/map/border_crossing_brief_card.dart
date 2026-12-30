/// Glanceable border-crossing brief for Route Review.
///
/// Built from [CountryRoadRulesRegistry] so the card cannot drift from the
/// same country catalogue the rest of the app already uses. Foreign countries
/// are the default; a single-country ride can still show a home summary.
library;

import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/l10n_extensions.dart';
import '../../services/country_road_rules.dart';

/// Expandable obsidian card listing road rules for countries on a route.
class BorderCrossingBriefCard extends StatefulWidget {
  const BorderCrossingBriefCard({
    super.key,
    required this.countryCodes,
    this.homeCountryCode,
    this.showSingleCountry = false,
  });

  /// ISO country codes in route order. Duplicates are ignored after the first.
  final List<String> countryCodes;

  /// Rider's home country. Matching codes are treated as domestic unless
  /// [showSingleCountry] is true and the route never leaves that country.
  final String? homeCountryCode;

  /// When true, a route that stays in one country still shows that summary.
  final bool showSingleCountry;

  @override
  State<BorderCrossingBriefCard> createState() =>
      _BorderCrossingBriefCardState();
}

class _BorderCrossingBriefCardState extends State<BorderCrossingBriefCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final briefs = BorderCrossingBrief.forRoute(
      countryCodes: widget.countryCodes,
      homeCountryCode: widget.homeCountryCode,
      showSingleCountry: widget.showSingleCountry,
      l10n: l10n,
    );
    if (briefs.isEmpty) return const SizedBox.shrink();

    return Material(
      color: TecColors.surface3,
      borderRadius: BorderRadius.circular(TecRadius.card),
      child: InkWell(
        key: const Key('border-crossing-brief-toggle'),
        borderRadius: BorderRadius.circular(TecRadius.card),
        onTap: () => setState(() => _expanded = !_expanded),
        child: Padding(
          padding: const EdgeInsets.all(TecSize.gap * 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      briefs.length == 1
                          ? l10n.roadRulesForCountry(briefs.single.profile.name)
                          : l10n.borderCrossingsCount('${briefs.length}'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: TecColors.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: TecSize.gap),
              Wrap(
                spacing: TecSize.gap,
                runSpacing: TecSize.gap,
                children: [
                  for (final brief in briefs)
                    _CountryChip(brief: brief, expanded: _expanded),
                ],
              ),
              if (_expanded) ...[
                const SizedBox(height: TecSize.gap * 2),
                for (final brief in briefs) ...[
                  _CountryDetail(brief: brief),
                  if (brief != briefs.last)
                    const SizedBox(height: TecSize.gap * 2),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Resolved brief for one country on the route.
class BorderCrossingBrief {
  const BorderCrossingBrief({
    required this.profile,
    required this.drivingAndUnits,
    required this.tollSummary,
    required this.lowEmissionSummary,
    required this.enforcementSummary,
    required this.fuelAndEmergency,
  });

  final CountryRoadProfile profile;
  final String drivingAndUnits;
  final String tollSummary;
  final String? lowEmissionSummary;
  final String enforcementSummary;
  final String fuelAndEmergency;

  static List<BorderCrossingBrief> forRoute({
    required List<String> countryCodes,
    String? homeCountryCode,
    bool showSingleCountry = false,
    AppLocalizations? l10n,
  }) {
    final home = homeCountryCode?.trim().toUpperCase();
    final seen = <String>{};
    final ordered = <String>[];
    for (final raw in countryCodes) {
      final code = raw.trim().toUpperCase();
      if (code.isEmpty || !seen.add(code)) continue;
      ordered.add(code);
    }

    final foreign = [
      for (final code in ordered)
        if (home == null || code != home) code,
    ];
    final selected = foreign.isNotEmpty
        ? foreign
        : (showSingleCountry ? ordered : const <String>[]);

    return [
      for (final code in selected)
        if (CountryRoadRulesRegistry.lookup(code) case final profile?)
          fromProfile(profile, l10n: l10n),
    ];
  }

  static BorderCrossingBrief fromProfile(
    CountryRoadProfile profile, {
    AppLocalizations? l10n,
  }) {
    final side = profile.drivingSide == RoadDrivingSide.left
        ? (l10n?.driveOnLeft ?? 'Drive on left')
        : (l10n?.driveOnRight ?? 'Drive on right');
    final units = profile.speedUnit == SpeedUnit.milesPerHour ? 'mph' : 'km/h';
    return BorderCrossingBrief(
      profile: profile,
      drivingAndUnits: '$side · $units',
      tollSummary: _tollSummary(profile, l10n: l10n),
      lowEmissionSummary: _lowEmissionSummary(profile.countryCode),
      enforcementSummary: switch (profile.enforcementPolicy) {
        EnforcementAlertPolicy.prohibited =>
          l10n?.camerasProhibited ?? 'Cameras & alerts prohibited',
        EnforcementAlertPolicy.fixedCamerasOnly =>
          l10n?.fixedCamerasOnly ?? 'Fixed cameras only',
        EnforcementAlertPolicy.allowed =>
          l10n?.cameraAlertsAllowed ?? 'Alerts allowed',
      },
      fuelAndEmergency:
          '${_fuelLabel(profile, l10n: l10n)} · ${_emergencyNumber(profile.countryCode)}',
    );
  }
}

class _CountryChip extends StatelessWidget {
  const _CountryChip({required this.brief, required this.expanded});

  final BorderCrossingBrief brief;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: Key('border-country-${brief.profile.countryCode}'),
      padding: const EdgeInsets.symmetric(
        horizontal: TecSize.gap + 2,
        vertical: TecSize.gap,
      ),
      // A line and no fill: the card is already the brightest step.
      decoration: BoxDecoration(
        border: Border.all(color: TecColors.textMuted),
        borderRadius: BorderRadius.circular(TecRadius.chip),
      ),
      child: Text(
        expanded
            ? '${brief.profile.countryCode} · ${brief.drivingAndUnits}'
            : brief.profile.name,
        style: const TextStyle(
          color: TecColors.text,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _CountryDetail extends StatelessWidget {
  const _CountryDetail({required this.brief});

  final BorderCrossingBrief brief;

  @override
  Widget build(BuildContext context) {
    final rows = <String>[
      brief.drivingAndUnits,
      brief.tollSummary,
      if (brief.lowEmissionSummary != null) brief.lowEmissionSummary!,
      brief.enforcementSummary,
      brief.fuelAndEmergency,
    ];
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            brief.profile.name,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: TecSize.gap),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                row,
                style: const TextStyle(
                  color: TecColors.textMuted,
                  height: 1.35,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _tollSummary(CountryRoadProfile profile, {AppLocalizations? l10n}) {
  return switch (profile.countryCode) {
    'CH' => 'CH CHF 40 vignette',
    'AT' => 'AT digital vignette',
    'FR' => 'FR Péage Class 5',
    'ES' => 'ES AP- tolls vary',
    'IT' => 'IT autostrada tolls',
    'GB' => 'UK tolls vary',
    'IE' => 'IE barrier tolls',
    'PT' => 'PT electronic tolls',
    'SI' => 'SI e-vignette',
    'HU' => 'HU D1M e-vignette',
    'US' => 'US tolls vary by state',
    _ => switch (profile.tollSystem) {
      TollSystem.none => l10n?.noGeneralToll ?? 'No general toll',
      TollSystem.vignette => '${profile.countryCode} vignette',
      TollSystem.barrierOrElectronic => '${profile.countryCode} tolls',
      TollSystem.mixed => '${profile.countryCode} tolls vary',
      TollSystem.unknown => l10n?.checkLocalTolls ?? 'Check local tolls',
    },
  };
}

String? _lowEmissionSummary(String countryCode) => switch (countryCode) {
  'FR' => 'Crit\'Air',
  'ES' => 'ES ZBE foreign registration',
  'IT' => 'IT ZTL',
  'DE' => 'DE Umweltplakette',
  'GB' => 'UK ULEZ / CAZ',
  'BE' => 'Brussels LEZ',
  'PT' => 'Lisbon LEZ',
  _ => null,
};

String _fuelLabel(CountryRoadProfile profile, {AppLocalizations? l10n}) {
  return switch (profile.countryCode) {
    'ES' => 'Gasolina 95 E5',
    'FR' => 'SP95-E10',
    'DE' => 'Super E5',
    'GB' => 'Unleaded E10',
    'IT' => 'Benzina',
    'AT' => 'Super E10',
    'CH' => 'Bleifrei 95',
    'IE' => 'Unleaded E10',
    'US' => 'Regular unleaded',
    'PT' => 'Gasolina 95',
    'NL' => 'Euro 95 E10',
    'BE' => 'Euro 95 E10',
    _ => switch (profile.standardPetrolGrade) {
      'e5' => 'Unleaded E5',
      'e10' => 'Unleaded E10',
      _ => l10n?.checkLocalFuelGrade ?? 'Check local fuel grade',
    },
  };
}

String _emergencyNumber(String countryCode) => switch (countryCode) {
  'US' || 'CA' || 'MX' => '911',
  'GB' || 'IE' || 'IM' || 'JE' || 'GG' => '999',
  'AU' => '000',
  'NZ' => '111',
  'JP' => '110',
  _ => '112',
};
