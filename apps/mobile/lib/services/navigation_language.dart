import 'dart:ui' show Locale;

import 'app_locale_service.dart';

/// The app publishes its resolved language here. Existing route planners and
/// speakers read it for each request, including during a ride.
abstract final class NavigationLanguage {
  static Locale currentLocale = const Locale('en', 'GB');
}

// Only supported directions dictionaries may go on the wire. In particular,
// a locale understood by the OS speech engine need not be a Valhalla language.
const _directionsLanguages = {
  'ar': 'ar-SA',
  'bg': 'bg-BG',
  'ca': 'ca-ES',
  'cs': 'cs-CZ',
  'da': 'da-DK',
  'de': 'de-DE',
  'el': 'el-GR',
  'en': 'en-GB',
  'es': 'es-ES',
  'et': 'et-EE',
  'fi': 'fi-FI',
  'fr': 'fr-FR',
  'hi': 'hi-IN',
  'hr': 'hr-HR',
  'hu': 'hu-HU',
  'id': 'id-ID',
  'it': 'it-IT',
  'ja': 'ja-JP',
  'ko': 'ko-KR',
  'lt': 'lt-LT',
  'lv': 'lv-LV',
  'nb': 'nb-NO',
  'nl': 'nl-NL',
  'pl': 'pl-PL',
  'pt': 'pt-PT',
  'ro': 'ro-RO',
  'ru': 'ru-RU',
  'sk': 'sk-SK',
  'sl': 'sl-SI',
  'sr': 'sr-RS',
  'sv': 'sv-SE',
  'th': 'th-TH',
  'tr': 'tr-TR',
  'uk': 'uk-UA',
  'vi': 'vi-VN',
  'zh': 'zh-TW',
};

String valhallaLanguageForLocale(Locale locale) =>
    switch ((locale.languageCode, locale.countryCode)) {
      ('en', 'US') => 'en-US',
      ('pt', 'BR') => 'pt-BR',
      (final language, _) => _directionsLanguages[language] ?? 'en-GB',
    };

/// Voice catalogues vary between platforms. Prefer the exact script and
/// region, then a regional voice, any matching language, and British English.
/// A language-only app locale still has a preferred regional pronunciation.
List<String> ttsLocaleCandidatesFor(Locale locale) {
  final language = locale.languageCode;
  final region = locale.countryCode;
  final regionalTag = switch (region) {
    '419' when language == 'es' => 'es-MX',
    final country? => '$language-$country',
    null => switch (language) {
      'bs' => 'bs-BA',
      'is' => 'is-IS',
      'mk' => 'mk-MK',
      'ms' => 'ms-MY',
      'sq' => 'sq-AL',
      _ => _directionsLanguages[language],
    },
  };
  return <String>{
    if (region != null || locale.scriptCode != null) locale.toLanguageTag(),
    ?regionalTag,
    language,
    'en-GB',
  }.toList(growable: false);
}

/// A default from the app's supported locales, never a replacement for a
/// rider's explicit language choice when crossing a border.
Locale primaryLocaleForCountry(String countryCode) =>
    AppLocaleService.localeForCountry(countryCode) ?? const Locale('en', 'GB');

bool isRtlLanguage(String languageCode) {
  final language = languageCode.trim().split(RegExp('[-_]')).first;
  return language.isNotEmpty && AppLocaleService.isRtlLocale(Locale(language));
}
