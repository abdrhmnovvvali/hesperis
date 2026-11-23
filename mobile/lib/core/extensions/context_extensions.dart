import 'package:flutter/material.dart';

import '../helpers/app_localizations.dart';

extension ContextExtensions on BuildContext {
  EdgeInsets get keyboardPadding => MediaQuery.viewInsetsOf(this);
  double get topPadding => MediaQuery.paddingOf(this).top;
  double get bottomPadding => MediaQuery.paddingOf(this).bottom;

  /// Translates a `LocaleKeys` value: `context.tr(LocaleKeys.today)`.
  String tr(String key) => AppLocalizations.of(this)?.translate(key) ?? key;
}

extension TemplateString on String {
  /// Replaces `{key}` placeholders: `'{name}, hi'.fill({'name': 'Nərmin'})`.
  String fill(Map<String, String> values) => values.entries.fold(
    this,
    (acc, e) => acc.replaceAll('{${e.key}}', e.value),
  );
}
