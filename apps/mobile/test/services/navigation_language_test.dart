import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/services/app_locale_service.dart';
import 'package:ride_relay/services/country_road_rules.dart';
import 'package:ride_relay/services/navigation_language.dart';

void main() {
  test('every reviewed country has a supported primary app locale', () {
    final countries = CountryRoadRulesRegistry.profiles.keys;
    expect(countries, hasLength(74));
    expect(
      AppLocaleService.countryPrimaryLanguageTag.keys,
      unorderedEquals(countries),
    );
    final locales = AppLocaleService.supportedLanguages.map((l) => l.locale);
    for (final country in countries) {
      final locale = primaryLocaleForCountry(country);
      expect(locales, contains(locale), reason: country);
      expect(
        locale.toLanguageTag(),
        AppLocaleService.countryPrimaryLanguageTag[country],
      );
    }
    expect(primaryLocaleForCountry(' br '), const Locale('pt', 'BR'));
    expect(primaryLocaleForCountry('MX'), const Locale('es', '419'));
    expect(primaryLocaleForCountry('HK').scriptCode, 'Hant');
    expect(primaryLocaleForCountry('AD').languageCode, 'ca');
    expect(primaryLocaleForCountry('ZZ'), const Locale('en', 'GB'));
  });

  test('all app languages map only to supported Valhalla dictionaries', () {
    const dictionaries = {
      'ar-SA',
      'bg-BG',
      'ca-ES',
      'cs-CZ',
      'da-DK',
      'de-DE',
      'el-GR',
      'en-GB',
      'en-US',
      'es-ES',
      'et-EE',
      'fi-FI',
      'fr-FR',
      'hi-IN',
      'hr-HR',
      'hu-HU',
      'id-ID',
      'it-IT',
      'ja-JP',
      'ko-KR',
      'lt-LT',
      'lv-LV',
      'nb-NO',
      'nl-NL',
      'pl-PL',
      'pt-BR',
      'pt-PT',
      'ro-RO',
      'ru-RU',
      'sk-SK',
      'sl-SI',
      'sr-RS',
      'sv-SE',
      'th-TH',
      'tr-TR',
      'uk-UA',
      'vi-VN',
      'zh-TW',
    };
    for (final tag in dictionaries) {
      final parts = tag.split('-');
      expect(valhallaLanguageForLocale(Locale(parts.first, parts.last)), tag);
    }
    for (final language in AppLocaleService.supportedLanguages) {
      final locale = language.locale;
      final directions = valhallaLanguageForLocale(locale);
      expect(dictionaries, contains(directions), reason: language.storageTag);
      const unsupported = {'is', 'sq', 'mk', 'bs', 'ms'};
      if (unsupported.contains(locale.languageCode)) {
        expect(directions, 'en-GB');
      } else {
        expect(directions.split('-').first, locale.languageCode);
      }
      final candidates = ttsLocaleCandidatesFor(locale);
      expect(candidates.first.split('-').first, locale.languageCode);
      expect(candidates, contains('en-GB'));
      expect(candidates.toSet(), hasLength(candidates.length));
    }
  });

  test('regional defaults never pass arbitrary app tags to Valhalla', () {
    expect(valhallaLanguageForLocale(const Locale('en')), 'en-GB');
    expect(valhallaLanguageForLocale(const Locale('en', 'AU')), 'en-GB');
    expect(valhallaLanguageForLocale(const Locale('pt')), 'pt-PT');
    expect(valhallaLanguageForLocale(const Locale('es', '419')), 'es-ES');
    expect(valhallaLanguageForLocale(primaryLocaleForCountry('TW')), 'zh-TW');
    expect(valhallaLanguageForLocale(const Locale('xx', 'ZZ')), 'en-GB');
  });

  test('speech matches script, region, language and English in order', () {
    expect(
      ttsLocaleCandidatesFor(
        const Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hant',
          countryCode: 'HK',
        ),
      ),
      ['zh-Hant-HK', 'zh-HK', 'zh', 'en-GB'],
    );
    expect(ttsLocaleCandidatesFor(primaryLocaleForCountry('TW')), [
      'zh-Hant',
      'zh-TW',
      'zh',
      'en-GB',
    ]);
    expect(ttsLocaleCandidatesFor(const Locale('fr', 'CA')), [
      'fr-CA',
      'fr',
      'en-GB',
    ]);
    expect(ttsLocaleCandidatesFor(const Locale('es', '419')), [
      'es-419',
      'es-MX',
      'es',
      'en-GB',
    ]);
    expect(ttsLocaleCandidatesFor(const Locale('ms')), [
      'ms-MY',
      'ms',
      'en-GB',
    ]);
    expect(ttsLocaleCandidatesFor(const Locale('en')), ['en-GB', 'en']);
  });

  test('RTL detection accepts language codes and regional spellings', () {
    for (final language in ['ar', 'he', 'fa', 'ur', 'AR-SA', 'he_IL']) {
      expect(isRtlLanguage(language), isTrue, reason: language);
    }
    for (final language in ['en', 'hi', 'fr', 'zh-Hant', '']) {
      expect(isRtlLanguage(language), isFalse, reason: language);
    }
  });
}
