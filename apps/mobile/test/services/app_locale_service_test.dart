import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ride_relay/services/app_locale_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppLocaleService', () {
    test('canonicalizes regional and fallback tags cleanly', () {
      expect(AppLocaleService.parseTag('en-GB'), const Locale('en', 'GB'));
      expect(AppLocaleService.parseTag('en_US'), const Locale('en', 'US'));
      expect(AppLocaleService.parseTag('en-AU'), const Locale('en', 'GB'));
      expect(
        AppLocaleService.parseTag('es-MX'),
        const Locale.fromSubtags(languageCode: 'es', countryCode: '419'),
      );
      expect(AppLocaleService.parseTag('es-ES'), const Locale('es'));
      expect(AppLocaleService.parseTag('pt-BR'), const Locale('pt', 'BR'));
      expect(AppLocaleService.parseTag('pt-PT'), const Locale('pt'));
      expect(AppLocaleService.parseTag('no-NO'), const Locale('nb'));
      expect(
        AppLocaleService.parseTag('zh-TW'),
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      );
      expect(AppLocaleService.parseTag('system'), isNull);
    });

    test('persists selection and notifies resolved locale callback', () async {
      SharedPreferences.setMockInitialValues({});
      final service = await AppLocaleService.load();
      addTearDown(service.dispose);

      expect(service.followsSystem, isTrue);
      expect(service.resolve(const Locale('fr', 'FR')), const Locale('fr'));

      final observed = <Locale>[];
      service.onResolvedLocaleChanged = observed.add;

      await service.setLocale(const Locale('de'));
      expect(service.overrideLocale, const Locale('de'));
      expect(service.selectedLanguage?.nativeName, 'Deutsch');
      expect(observed, [const Locale('de')]);

      final reloaded = await AppLocaleService.load();
      addTearDown(reloaded.dispose);
      expect(reloaded.overrideLocale, const Locale('de'));

      await service.useSystemDefault();
      expect(service.followsSystem, isTrue);
      expect((await AppLocaleService.load()).overrideLocale, isNull);
    });

    test('identifies RTL locales accurately', () {
      expect(AppLocaleService.isRtlLocale(const Locale('ar')), isTrue);
      expect(AppLocaleService.isRtlLocale(const Locale('en', 'GB')), isFalse);
      expect(AppLocaleService.isRtlLocale(const Locale('ja')), isFalse);
    });
  });
}
