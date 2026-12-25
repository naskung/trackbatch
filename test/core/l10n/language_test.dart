import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:trackbatch/core/l10n/app_formats.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/core/l10n/language_cubit.dart';

import '../../helpers/fakes.dart';

void main() {
  setUpAll(initializeDateFormatting);

  test('defaults to Thai and remembers the choice', () {
    final preference = MemoryLanguagePreference();
    final cubit = LanguageCubit(preference);
    expect(cubit.state, AppLanguage.th);
    expect(preference.code, 'th');
    cubit.select(AppLanguage.zhHans);
    expect(preference.code, 'zh-Hans');
    expect(LanguageCubit(preference).state, AppLanguage.zhHans);
    expect(LanguageCubit(MemoryLanguagePreference('xx')).state, AppLanguage.th);
  });

  test('formats dates for each language', () {
    final time = DateTime(2026, 12, 7, 14, 5);
    expect(
      const AppFormats(AppLanguage.th).dateTime(time),
      '7 ธ.ค. 2569 14:05 น.',
    );
    expect(
      const AppFormats(AppLanguage.en).dateTime(time),
      '7 Dec 2026, 14:05',
    );
    expect(
      const AppFormats(AppLanguage.zhHans).dateTime(time),
      '2026年12月7日 14:05',
    );
    expect(AppFormats.sortable(time), '2026-12-07 14:05');
  });

  test('short times drop the year only for the current year', () {
    final time = DateTime(2026, 12, 7, 14, 5);
    for (final (language, short, past) in [
      (AppLanguage.th, '7 ธ.ค. 14:05', '7 ธ.ค. 2569'),
      (AppLanguage.en, '7 Dec 14:05', '7 Dec 2026'),
      (AppLanguage.zhHans, '12月7日 14:05', '2026年12月7日'),
    ]) {
      final formats = AppFormats(language);
      expect(formats.shortDateTime(time, now: DateTime(2026, 12, 31)), short);
      expect(formats.shortDateTime(time, now: DateTime(2027)), past);
    }
  });
}
