import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// The `intl` locale for [locale]'s date names: Traditional Chinese reads as Taiwan's, and a language
/// without date data falls back to English.
String? intlDateLocale(Locale locale) {
  final tag = locale.languageCode == 'zh' && locale.scriptCode == 'Hant'
      ? 'zh_TW'
      : locale.toLanguageTag().replaceAll('-', '_');
  return Intl.verifiedLocale(tag, DateFormat.localeExists, onFailure: (_) => 'en_US');
}

/// The numeric or short written date of the date and time fields: numbers in Korean, a month name elsewhere.
DateFormat fieldDateFormat(String? locale) =>
    locale != null && locale.startsWith('ko') ? DateFormat.yMd(locale) : DateFormat.yMMMd(locale);

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
