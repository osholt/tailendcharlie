import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ride_relay/controllers/distance_unit_controller.dart';
import 'package:ride_relay/controllers/map_style_mode_controller.dart';
import 'package:ride_relay/controllers/rider_profile_controller.dart';
import 'package:ride_relay/controllers/speed_limit_display_controller.dart';
import 'package:ride_relay/features/map/border_crossing_brief_card.dart';
import 'package:ride_relay/features/pro/tec_pro_sheet.dart';
import 'package:ride_relay/features/settings/unit_settings_sheet.dart';
import 'package:ride_relay/l10n/generated/app_localizations.dart';
import 'package:ride_relay/services/app_locale_service.dart';
import 'package:ride_relay/services/country_road_rules.dart';

void main() {
  group('ARB localization completeness', () {
    test('all 44 ARB files match app_en.arb keys and placeholders', () {
      final l10nDir = Directory('lib/l10n');
      expect(l10nDir.existsSync(), isTrue);

      final templateFile = File('lib/l10n/app_en.arb');
      final template =
          jsonDecode(templateFile.readAsStringSync()) as Map<String, dynamic>;
      final templateKeys = <String>{
        for (final key in template.keys)
          if (!key.startsWith('@')) key,
      };
      expect(templateKeys.length, greaterThanOrEqualTo(120));

      final placeholderPattern = RegExp(r'\{([A-Za-z0-9_]+)\}');
      final expectedPlaceholders = <String, Set<String>>{
        for (final key in templateKeys)
          key: {
            for (final match in placeholderPattern.allMatches(
              template[key] as String,
            ))
              match.group(1)!,
          },
      };

      final arbFiles =
          l10nDir
              .listSync()
              .whereType<File>()
              .where((f) => f.path.endsWith('.arb'))
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));
      expect(arbFiles.length, 44);

      for (final file in arbFiles) {
        final decoded =
            jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        final keys = <String>{
          for (final key in decoded.keys)
            if (!key.startsWith('@')) key,
        };
        expect(
          keys,
          equals(templateKeys),
          reason: 'Key mismatch in ${file.path}',
        );
        for (final key in templateKeys) {
          final value = decoded[key];
          expect(value, isA<String>(), reason: '${file.path}:$key');
          expect(
            (value as String).trim(),
            isNotEmpty,
            reason: 'Empty translation in ${file.path}:$key',
          );
          final actualPlaceholders = {
            for (final match in placeholderPattern.allMatches(value))
              match.group(1)!,
          };
          expect(
            actualPlaceholders,
            equals(expectedPlaceholders[key]),
            reason: 'Placeholder mismatch in ${file.path}:$key',
          );
        }
      }
    });

    test('all 74 reviewed countries map to a supported app locale', () {
      expect(CountryRoadRulesRegistry.profiles.length, 74);
      final supportedTags = {
        for (final lang in AppLocaleService.supportedLanguages) lang.storageTag,
      };
      for (final countryCode in CountryRoadRulesRegistry.profiles.keys) {
        final tag = AppLocaleService.countryPrimaryLanguageTag[countryCode];
        expect(tag, isNotNull, reason: 'Missing language map for $countryCode');
        expect(
          supportedTags.contains(tag),
          isTrue,
          reason: 'Unbacked language tag $tag for $countryCode',
        );
        final locale = AppLocaleService.localeForCountry(countryCode);
        expect(locale, isNotNull);
        final l10n = lookupAppLocalizations(locale!);
        expect(l10n.settingsTitle, isNotEmpty);
        expect(l10n.plannedFuelStopsTitle, isNotEmpty);
        expect(l10n.navTurnLeft, isNotEmpty);
      }
    });

    test('lookupAppLocalizations succeeds for every selectable language', () {
      for (final lang in AppLocaleService.supportedLanguages) {
        final l10n = lookupAppLocalizations(lang.locale);
        expect(l10n.settingsTitle, isNotEmpty, reason: lang.storageTag);
        expect(
          l10n.rejoinRideLabel('482910'),
          contains('482910'),
          reason: lang.storageTag,
        );
        expect(
          l10n.borderCrossingsCount('3'),
          contains('3'),
          reason: lang.storageTag,
        );
        expect(
          l10n.navRoundaboutExit('2'),
          contains('2'),
          reason: lang.storageTag,
        );
      }
    });
  });

  group('Localized widget rendering and RTL support', () {
    testWidgets('Arabic switches directionality to RTL and localizes UI', (
      tester,
    ) async {
      TextDirection? observedDirection;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                observedDirection = Directionality.of(context);
                return const SingleChildScrollView(
                  child: Column(
                    children: [
                      BorderCrossingBriefCard(
                        countryCodes: ['AE', 'OM'],
                        showSingleCountry: true,
                      ),
                      TecProSheet(monetisationEnabled: false),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(observedDirection, TextDirection.rtl);
      expect(find.text('معابر حدودية · 2 دول'), findsOneWidget);
      expect(find.text('المجاني و Pro'), findsOneWidget);
    });

    testWidgets('Japanese and German render localized labels in LTR', (
      tester,
    ) async {
      for (final (locale, expectedProSection) in const [
        (Locale('ja'), '無料と Pro'),
        (Locale('de'), 'Gratis & Pro'),
        (Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'), '免費與 Pro'),
      ]) {
        TextDirection? observedDirection;
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  observedDirection = Directionality.of(context);
                  return const TecProSheet(monetisationEnabled: false);
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(observedDirection, TextDirection.ltr);
        expect(find.text(expectedProSection), findsOneWidget);
      }
    });

    testWidgets('Settings language picker filters and switches live', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final localeService = AppLocaleService.inMemory();
      final units = DistanceUnitController.forLocale(const Locale('en', 'GB'));
      final mapStyle = await MapStyleModeController.load();
      final profile = await RiderProfileController.load();
      final speedLimit = SpeedLimitDisplayController.inMemory();
      addTearDown(() {
        localeService.dispose();
        units.dispose();
        mapStyle.dispose();
        profile.dispose();
        speedLimit.dispose();
      });

      await tester.pumpWidget(
        AnimatedBuilder(
          animation: localeService,
          builder: (context, _) => MaterialApp(
            locale: localeService.overrideLocale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: UnitSettingsSheet(
                controller: units,
                mapStyleMode: mapStyle,
                riderProfile: profile,
                speedLimitDisplay: speedLimit,
                localeService: localeService,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      await tester.tap(find.byKey(const Key('open-app-language-picker')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('language-search-field')),
        'Japanese',
      );
      await tester.pumpAndSettle();

      final jaOption = find.byKey(const Key('language-option-ja'));
      expect(jaOption, findsOneWidget);
      await tester.tap(jaOption);
      await tester.pumpAndSettle();

      expect(localeService.overrideLocale, const Locale('ja'));
      expect(find.text('設定'), findsOneWidget);

      await tester.tap(find.byKey(const Key('open-app-language-picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('language-option-system')));
      await tester.pumpAndSettle();

      expect(localeService.followsSystem, isTrue);
      expect(find.text('Settings'), findsOneWidget);
    });
  });
}
