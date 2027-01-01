import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One user-selectable application language with its native endonym.
@immutable
class SupportedAppLanguage {
  const SupportedAppLanguage({
    required this.locale,
    required this.storageTag,
    required this.nativeName,
    required this.englishName,
  });

  final Locale locale;

  /// Canonical BCP-47 tag persisted in preferences (e.g. `en-GB`, `zh-Hant`).
  final String storageTag;

  /// Language name in its own script for the Settings picker.
  final String nativeName;

  /// English name for searchability in the Settings picker.
  final String englishName;

  bool get isRtl => AppLocaleService.isRtlLocale(locale);
}

/// Persists and broadcasts the rider's chosen app language.
///
/// A null [overrideLocale] follows the operating system locale (resolved to the
/// closest supported language, defaulting to English).
class AppLocaleService extends ChangeNotifier {
  AppLocaleService._(this._preferences, this._overrideLocale);

  factory AppLocaleService.inMemory({Locale? overrideLocale}) =>
      AppLocaleService._(null, _canonicalize(overrideLocale));

  static const preferenceKey = 'app_locale_override_v1';

  /// Shared singleton used by [RideRelayApp] and Settings when no custom
  /// instance is injected (for example in production startup).
  static final AppLocaleService shared = AppLocaleService.inMemory();

  final SharedPreferences? _preferences;
  Locale? _overrideLocale;

  /// Optional callback notified whenever the resolved locale changes (used to
  /// keep Valhalla/TTS navigation language in sync).
  void Function(Locale locale)? onResolvedLocaleChanged;

  /// Every locale backed by a full ARB bundle in `lib/l10n/`, covering the
  /// official languages of all 74 reviewed countries in
  /// `CountryRoadRulesRegistry`.
  static const List<SupportedAppLanguage> supportedLanguages = [
    SupportedAppLanguage(
      locale: Locale('en', 'GB'),
      storageTag: 'en-GB',
      nativeName: 'English (UK)',
      englishName: 'English (UK)',
    ),
    SupportedAppLanguage(
      locale: Locale('en', 'US'),
      storageTag: 'en-US',
      nativeName: 'English (US)',
      englishName: 'English (US)',
    ),
    SupportedAppLanguage(
      locale: Locale('es'),
      storageTag: 'es',
      nativeName: 'Español (España)',
      englishName: 'Spanish (Spain)',
    ),
    SupportedAppLanguage(
      locale: Locale.fromSubtags(languageCode: 'es', countryCode: '419'),
      storageTag: 'es-419',
      nativeName: 'Español (Latinoamérica)',
      englishName: 'Spanish (Latin America)',
    ),
    SupportedAppLanguage(
      locale: Locale('fr'),
      storageTag: 'fr',
      nativeName: 'Français',
      englishName: 'French',
    ),
    SupportedAppLanguage(
      locale: Locale('de'),
      storageTag: 'de',
      nativeName: 'Deutsch',
      englishName: 'German',
    ),
    SupportedAppLanguage(
      locale: Locale('it'),
      storageTag: 'it',
      nativeName: 'Italiano',
      englishName: 'Italian',
    ),
    SupportedAppLanguage(
      locale: Locale('pt'),
      storageTag: 'pt',
      nativeName: 'Português (Portugal)',
      englishName: 'Portuguese (Portugal)',
    ),
    SupportedAppLanguage(
      locale: Locale('pt', 'BR'),
      storageTag: 'pt-BR',
      nativeName: 'Português (Brasil)',
      englishName: 'Portuguese (Brazil)',
    ),
    SupportedAppLanguage(
      locale: Locale('nl'),
      storageTag: 'nl',
      nativeName: 'Nederlands',
      englishName: 'Dutch',
    ),
    SupportedAppLanguage(
      locale: Locale('ca'),
      storageTag: 'ca',
      nativeName: 'Català',
      englishName: 'Catalan',
    ),
    SupportedAppLanguage(
      locale: Locale('nb'),
      storageTag: 'nb',
      nativeName: 'Norsk bokmål',
      englishName: 'Norwegian Bokmål',
    ),
    SupportedAppLanguage(
      locale: Locale('sv'),
      storageTag: 'sv',
      nativeName: 'Svenska',
      englishName: 'Swedish',
    ),
    SupportedAppLanguage(
      locale: Locale('da'),
      storageTag: 'da',
      nativeName: 'Dansk',
      englishName: 'Danish',
    ),
    SupportedAppLanguage(
      locale: Locale('fi'),
      storageTag: 'fi',
      nativeName: 'Suomi',
      englishName: 'Finnish',
    ),
    SupportedAppLanguage(
      locale: Locale('is'),
      storageTag: 'is',
      nativeName: 'Íslenska',
      englishName: 'Icelandic',
    ),
    SupportedAppLanguage(
      locale: Locale('pl'),
      storageTag: 'pl',
      nativeName: 'Polski',
      englishName: 'Polish',
    ),
    SupportedAppLanguage(
      locale: Locale('cs'),
      storageTag: 'cs',
      nativeName: 'Čeština',
      englishName: 'Czech',
    ),
    SupportedAppLanguage(
      locale: Locale('sk'),
      storageTag: 'sk',
      nativeName: 'Slovenčina',
      englishName: 'Slovak',
    ),
    SupportedAppLanguage(
      locale: Locale('hu'),
      storageTag: 'hu',
      nativeName: 'Magyar',
      englishName: 'Hungarian',
    ),
    SupportedAppLanguage(
      locale: Locale('sl'),
      storageTag: 'sl',
      nativeName: 'Slovenščina',
      englishName: 'Slovenian',
    ),
    SupportedAppLanguage(
      locale: Locale('hr'),
      storageTag: 'hr',
      nativeName: 'Hrvatski',
      englishName: 'Croatian',
    ),
    SupportedAppLanguage(
      locale: Locale('el'),
      storageTag: 'el',
      nativeName: 'Ελληνικά',
      englishName: 'Greek',
    ),
    SupportedAppLanguage(
      locale: Locale('ro'),
      storageTag: 'ro',
      nativeName: 'Română',
      englishName: 'Romanian',
    ),
    SupportedAppLanguage(
      locale: Locale('bg'),
      storageTag: 'bg',
      nativeName: 'Български',
      englishName: 'Bulgarian',
    ),
    SupportedAppLanguage(
      locale: Locale('sr'),
      storageTag: 'sr',
      nativeName: 'Српски',
      englishName: 'Serbian',
    ),
    SupportedAppLanguage(
      locale: Locale('bs'),
      storageTag: 'bs',
      nativeName: 'Bosanski',
      englishName: 'Bosnian',
    ),
    SupportedAppLanguage(
      locale: Locale('sq'),
      storageTag: 'sq',
      nativeName: 'Shqip',
      englishName: 'Albanian',
    ),
    SupportedAppLanguage(
      locale: Locale('mk'),
      storageTag: 'mk',
      nativeName: 'Македонски',
      englishName: 'Macedonian',
    ),
    SupportedAppLanguage(
      locale: Locale('et'),
      storageTag: 'et',
      nativeName: 'Eesti',
      englishName: 'Estonian',
    ),
    SupportedAppLanguage(
      locale: Locale('lv'),
      storageTag: 'lv',
      nativeName: 'Latviešu',
      englishName: 'Latvian',
    ),
    SupportedAppLanguage(
      locale: Locale('lt'),
      storageTag: 'lt',
      nativeName: 'Lietuvių',
      englishName: 'Lithuanian',
    ),
    SupportedAppLanguage(
      locale: Locale('tr'),
      storageTag: 'tr',
      nativeName: 'Türkçe',
      englishName: 'Turkish',
    ),
    SupportedAppLanguage(
      locale: Locale('ja'),
      storageTag: 'ja',
      nativeName: '日本語',
      englishName: 'Japanese',
    ),
    SupportedAppLanguage(
      locale: Locale('ko'),
      storageTag: 'ko',
      nativeName: '한국어',
      englishName: 'Korean',
    ),
    SupportedAppLanguage(
      locale: Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      storageTag: 'zh-Hant',
      nativeName: '繁體中文',
      englishName: 'Traditional Chinese',
    ),
    SupportedAppLanguage(
      locale: Locale('th'),
      storageTag: 'th',
      nativeName: 'ไทย',
      englishName: 'Thai',
    ),
    SupportedAppLanguage(
      locale: Locale('vi'),
      storageTag: 'vi',
      nativeName: 'Tiếng Việt',
      englishName: 'Vietnamese',
    ),
    SupportedAppLanguage(
      locale: Locale('ms'),
      storageTag: 'ms',
      nativeName: 'Bahasa Melayu',
      englishName: 'Malay',
    ),
    SupportedAppLanguage(
      locale: Locale('id'),
      storageTag: 'id',
      nativeName: 'Bahasa Indonesia',
      englishName: 'Indonesian',
    ),
    SupportedAppLanguage(
      locale: Locale('hi'),
      storageTag: 'hi',
      nativeName: 'हिन्दी',
      englishName: 'Hindi',
    ),
    SupportedAppLanguage(
      locale: Locale('ar'),
      storageTag: 'ar',
      nativeName: 'العربية',
      englishName: 'Arabic',
    ),
  ];

  /// Maps every one of the 74 reviewed ISO country codes in
  /// `CountryRoadRulesRegistry` to its primary supported language tag.
  static const Map<String, String> countryPrimaryLanguageTag = {
    'GB': 'en-GB',
    'IM': 'en-GB',
    'JE': 'en-GB',
    'GG': 'en-GB',
    'IE': 'en-GB',
    'MT': 'en-GB',
    'GI': 'en-GB',
    'AU': 'en-GB',
    'NZ': 'en-GB',
    'SG': 'en-GB',
    'ZA': 'en-GB',
    'NA': 'en-GB',
    'US': 'en-US',
    'CA': 'en-US',
    'ES': 'es',
    'MX': 'es-419',
    'AR': 'es-419',
    'CL': 'es-419',
    'CO': 'es-419',
    'PE': 'es-419',
    'UY': 'es-419',
    'EC': 'es-419',
    'CR': 'es-419',
    'PA': 'es-419',
    'FR': 'fr',
    'MC': 'fr',
    'BE': 'nl',
    'LU': 'fr',
    'DE': 'de',
    'AT': 'de',
    'CH': 'de',
    'LI': 'de',
    'IT': 'it',
    'SM': 'it',
    'PT': 'pt',
    'BR': 'pt-BR',
    'NL': 'nl',
    'AD': 'ca',
    'NO': 'nb',
    'SE': 'sv',
    'DK': 'da',
    'FI': 'fi',
    'IS': 'is',
    'PL': 'pl',
    'CZ': 'cs',
    'SK': 'sk',
    'HU': 'hu',
    'SI': 'sl',
    'HR': 'hr',
    'GR': 'el',
    'CY': 'el',
    'RO': 'ro',
    'BG': 'bg',
    'RS': 'sr',
    'ME': 'sr',
    'BA': 'bs',
    'AL': 'sq',
    'MK': 'mk',
    'EE': 'et',
    'LV': 'lv',
    'LT': 'lt',
    'TR': 'tr',
    'JP': 'ja',
    'KR': 'ko',
    'TW': 'zh-Hant',
    'HK': 'zh-Hant',
    'TH': 'th',
    'VN': 'vi',
    'MY': 'ms',
    'ID': 'id',
    'IN': 'hi',
    'AE': 'ar',
    'OM': 'ar',
    'MA': 'ar',
  };

  /// Explicit override chosen in Settings, or null for system default.
  Locale? get overrideLocale => _overrideLocale;

  bool get followsSystem => _overrideLocale == null;

  /// Effective locale given the device's [systemLocale].
  Locale resolve(Locale systemLocale) =>
      _overrideLocale ?? _matchSupported(systemLocale);

  /// Entry for the currently chosen override, or null when following system.
  SupportedAppLanguage? get selectedLanguage =>
      _overrideLocale == null ? null : describe(_overrideLocale!);

  static SupportedAppLanguage? describe(Locale locale) {
    final normalized = _canonicalize(locale);
    if (normalized == null) return null;
    for (final language in supportedLanguages) {
      if (_sameLocale(language.locale, normalized)) return language;
    }
    return null;
  }

  static Locale? localeForCountry(String countryCode) {
    final tag = countryPrimaryLanguageTag[countryCode.trim().toUpperCase()];
    return tag == null ? null : parseTag(tag);
  }

  static bool isRtlLocale(Locale locale) => const {
    'ar',
    'he',
    'fa',
    'ur',
  }.contains(locale.languageCode.toLowerCase());

  static Locale? parseTag(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty || trimmed == 'system') return null;
    final parts = trimmed.replaceAll('_', '-').split('-');
    if (parts.isEmpty) return null;
    final lang = parts[0].toLowerCase();
    String? script;
    String? country;
    for (final part in parts.skip(1)) {
      if (part.length == 4) {
        script = part[0].toUpperCase() + part.substring(1).toLowerCase();
      } else if (part.length == 2 || part.length == 3) {
        country = part.toUpperCase();
      }
    }
    return _canonicalize(
      Locale.fromSubtags(
        languageCode: lang,
        scriptCode: script,
        countryCode: country,
      ),
    );
  }

  static Future<AppLocaleService> load({SharedPreferences? preferences}) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    final raw = prefs.getString(preferenceKey);
    return AppLocaleService._(prefs, parseTag(raw));
  }

  /// Hydrates [shared] from [SharedPreferences] once on startup.
  static Future<void> hydrateShared({SharedPreferences? preferences}) async {
    try {
      final prefs = preferences ?? await SharedPreferences.getInstance();
      final parsed = parseTag(prefs.getString(preferenceKey));
      if (!_sameNullableLocale(shared._overrideLocale, parsed)) {
        shared._overrideLocale = parsed;
        shared._notify(
          shared.resolve(WidgetsBinding.instance.platformDispatcher.locale),
        );
      }
    } on Object {
      // Missing plugin storage in isolated widget tests leaves system default.
    }
  }

  Future<void> setLocale(Locale? locale) async {
    final canonical = _canonicalize(locale);
    if (_sameNullableLocale(_overrideLocale, canonical)) return;
    _overrideLocale = canonical;
    final prefs = _preferences ?? await _tryPreferences();
    if (prefs != null) {
      if (canonical == null) {
        await prefs.remove(preferenceKey);
      } else {
        final entry = describe(canonical);
        await prefs.setString(
          preferenceKey,
          entry?.storageTag ?? canonical.toLanguageTag(),
        );
      }
    }
    _notify(resolve(WidgetsBinding.instance.platformDispatcher.locale));
  }

  Future<void> useSystemDefault() => setLocale(null);

  void _notify(Locale resolved) {
    onResolvedLocaleChanged?.call(resolved);
    notifyListeners();
  }

  static Future<SharedPreferences?> _tryPreferences() async {
    try {
      return await SharedPreferences.getInstance();
    } on Object {
      return null;
    }
  }

  static Locale? _canonicalize(Locale? locale) {
    if (locale == null) return null;
    for (final language in supportedLanguages) {
      if (_sameLocale(language.locale, locale)) return language.locale;
    }
    final lang = locale.languageCode.toLowerCase();
    if (lang == 'en') {
      return locale.countryCode?.toUpperCase() == 'US'
          ? const Locale('en', 'US')
          : const Locale('en', 'GB');
    }
    if (lang == 'es') {
      const latam = {
        '419',
        'AR',
        'BO',
        'CL',
        'CO',
        'CR',
        'CU',
        'DO',
        'EC',
        'GT',
        'HN',
        'MX',
        'NI',
        'PA',
        'PE',
        'PR',
        'PY',
        'SV',
        'UY',
        'VE',
      };
      return latam.contains(locale.countryCode?.toUpperCase())
          ? const Locale.fromSubtags(languageCode: 'es', countryCode: '419')
          : const Locale('es');
    }
    if (lang == 'pt') {
      return locale.countryCode?.toUpperCase() == 'BR'
          ? const Locale('pt', 'BR')
          : const Locale('pt');
    }
    if (lang == 'zh') {
      return const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant');
    }
    if (lang == 'no') return const Locale('nb');
    for (final language in supportedLanguages) {
      if (language.locale.languageCode == lang) return language.locale;
    }
    return null;
  }

  static Locale _matchSupported(Locale systemLocale) =>
      _canonicalize(systemLocale) ?? const Locale('en', 'GB');

  static bool _sameLocale(Locale a, Locale b) =>
      a.languageCode.toLowerCase() == b.languageCode.toLowerCase() &&
      (a.scriptCode ?? '').toLowerCase() ==
          (b.scriptCode ?? '').toLowerCase() &&
      (a.countryCode ?? '').toUpperCase() ==
          (b.countryCode ?? '').toUpperCase();

  static bool _sameNullableLocale(Locale? a, Locale? b) =>
      a == null && b == null || (a != null && b != null && _sameLocale(a, b));
}
