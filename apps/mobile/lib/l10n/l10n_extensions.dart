import 'package:flutter/widgets.dart';

import 'generated/app_localizations.dart';

/// Safe access to [AppLocalizations] that falls back to English when a widget
/// is pumped in isolation without localization delegates (such as unit widget
/// tests wrapping a single sheet in a bare `MaterialApp`).
extension TecL10n on BuildContext {
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ??
      lookupAppLocalizations(const Locale('en'));
}
