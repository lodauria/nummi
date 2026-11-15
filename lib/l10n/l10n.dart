// Languages of the app. UI text lives in app_en.arb / app_it.arb; app_localizations*.dart are
// generated from them (`flutter gen-l10n`, also run by `flutter pub get` / build).

import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// Supported languages. English comes first: it is used when the phone language is not supported.
const appLanguages = ['en', 'it'];

/// Language names shown in the language picker, each written in its own language.
const languageNames = {'en': 'English', 'it': 'Italiano'};

/// Language choice: 'system' (follow the phone) or one of [appLanguages].
const systemLanguage = 'system';

/// The language for a [choice], falling back to English for unsupported phone languages.
Locale resolveLocale(String choice, Locale phone) {
  final code = choice == systemLanguage ? phone.languageCode : choice;
  return Locale(appLanguages.contains(code) ? code : appLanguages.first);
}

/// Texts in the language the app is showing, for code without a BuildContext (model, state,
/// formatting). Kept in step with the UI by AppState.
AppLocalizations appText = lookupAppLocalizations(const Locale('en'));

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Splits a `|`-separated list from the ARB files (month names, default subcategories).
List<String> splitList(String s) => s.split('|');
