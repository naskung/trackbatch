import 'package:intl/intl.dart';
import 'package:trackbatch/core/l10n/app_language.dart';

class AppFormats {
  const AppFormats(this.language);

  final AppLanguage language;

  String dateTime(DateTime value) {
    final local = value.toLocal();
    final locale = language.intlLocale;
    final time = DateFormat.Hm(locale).format(local);
    return switch (language) {
      AppLanguage.th =>
        '${DateFormat('d MMM', locale).format(local)} ${local.year + 543} $time',
      AppLanguage.en => '${DateFormat('d MMM y', locale).format(local)}, $time',
      AppLanguage.zhHans =>
        '${DateFormat('y年M月d日', locale).format(local)} $time',
    };
  }

  String shortDateTime(DateTime value, {DateTime? now}) {
    final local = value.toLocal();
    if (local.year != (now ?? DateTime.now()).year) return date(local);
    final locale = language.intlLocale;
    final time = DateFormat('HH:mm', locale).format(local);
    return switch (language) {
      AppLanguage.th ||
      AppLanguage.en => '${DateFormat('d MMM', locale).format(local)} $time',
      AppLanguage.zhHans => '${DateFormat('M月d日', locale).format(local)} $time',
    };
  }

  String date(DateTime value) {
    final locale = language.intlLocale;
    return switch (language) {
      AppLanguage.th =>
        '${DateFormat('d MMM', locale).format(value)} ${value.year + 543}',
      AppLanguage.en => DateFormat('d MMM y', locale).format(value),
      AppLanguage.zhHans => DateFormat('y年M月d日', locale).format(value),
    };
  }

  String time(DateTime value) =>
      DateFormat.Hm(language.intlLocale).format(value.toLocal());

  static String sortable(DateTime value) =>
      DateFormat('yyyy-MM-dd HH:mm').format(value.toLocal());

  String number(int value) =>
      NumberFormat.decimalPattern(language.intlLocale).format(value);
}
