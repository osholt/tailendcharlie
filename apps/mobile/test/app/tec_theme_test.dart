import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/app/tec_theme.dart';

/// The theme is what a screen gets when it says nothing about colour, so what
/// these check is the look of every sheet, menu and dialog nobody styled.
void main() {
  final scheme = tecTheme().colorScheme;

  test('no surface is tinted by the brand orange', () {
    // Seeding the scheme from orange made every container a shade of brown.
    final surfaces = {
      'surface': scheme.surface,
      'surfaceDim': scheme.surfaceDim,
      'surfaceBright': scheme.surfaceBright,
      'surfaceContainerLowest': scheme.surfaceContainerLowest,
      'surfaceContainerLow': scheme.surfaceContainerLow,
      'surfaceContainer': scheme.surfaceContainer,
      'surfaceContainerHigh': scheme.surfaceContainerHigh,
      'surfaceContainerHighest': scheme.surfaceContainerHighest,
      'secondaryContainer': scheme.secondaryContainer,
      'tertiaryContainer': scheme.tertiaryContainer,
      'primaryContainer': scheme.primaryContainer,
    };
    for (final MapEntry(key: name, value: color) in surfaces.entries) {
      expect(
        color.r,
        lessThanOrEqualTo(color.b),
        reason: '$name $color is warmer than it is cool',
      );
    }
  });

  test('words can be read on every surface', () {
    const surfaces = [
      TecColors.background,
      TecColors.surface1,
      TecColors.surface2,
      TecColors.surface3,
    ];
    for (final surface in surfaces) {
      expect(_contrast(TecColors.text, surface), greaterThanOrEqualTo(7));
      expect(
        _contrast(TecColors.textMuted, surface),
        greaterThanOrEqualTo(4.5),
        reason: 'muted text on $surface',
      );
      expect(
        _contrast(TecColors.dangerText, surface),
        greaterThanOrEqualTo(4.5),
        reason: 'danger text on $surface',
      );
    }
    expect(_contrast(TecColors.onBrand, TecColors.brand), greaterThan(4.5));
    expect(_contrast(TecColors.onCaution, TecColors.caution), greaterThan(4.5));
    // SOS is large, bold type, for which WCAG asks 3:1; it does better.
    expect(_contrast(TecColors.onDanger, TecColors.danger), greaterThan(4.5));
  });
}

double _contrast(Color a, Color b) {
  final (first, second) = (a.computeLuminance(), b.computeLuminance());
  final (light, dark) = first > second ? (first, second) : (second, first);
  return (light + 0.05) / (dark + 0.05);
}
