import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// The languages the app is written in, by their own names.
const appLanguages = {'en': 'English', 'zh': '简体中文', 'ms': 'Bahasa Melayu'};

AppLocalizations _current = lookupAppLocalizations(const Locale('en'));

/// Strings in the user's language, for code that has no [BuildContext]:
/// models, services, notifications and errors.
///
/// Set by [useLanguage]; English until then, and in other isolates.
AppLocalizations get l10n => _current;

/// The language for a [choice] from the settings (empty: follow the system),
/// given the languages the user prefers on this device.
Locale resolveLanguage(String choice, List<Locale> preferred) {
  if (appLanguages.containsKey(choice)) return Locale(choice);
  for (final p in preferred) {
    if (appLanguages.containsKey(p.languageCode)) return Locale(p.languageCode);
  }
  return const Locale('en');
}

/// Makes [locale] the language of [l10n]. Returns whether it changed.
bool useLanguage(Locale locale) {
  if (_current.localeName == locale.languageCode) return false;
  _current = lookupAppLocalizations(locale);
  return true;
}

extension L10nContext on BuildContext {
  /// The same strings, for widgets; rebuilds them when the language changes.
  AppLocalizations get l10n => AppLocalizations.of(this) ?? _current;
}
