import 'dart:ui';

enum AppLanguage {
  th('th', Locale('th'), 'ไทย'),
  en('en', Locale('en'), 'English'),
  zhHans(
    'zh-Hans',
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
    '简体中文',
  );

  const AppLanguage(this.code, this.locale, this.nativeName);

  final String code;
  final Locale locale;
  final String nativeName;

  String get intlLocale => switch (this) {
    AppLanguage.th => 'th',
    AppLanguage.en => 'en',
    AppLanguage.zhHans => 'zh',
  };

  static AppLanguage fromCode(String? code) {
    for (final language in values) {
      if (language.code == code) {
        return language;
      }
    }
    return AppLanguage.th;
  }
}
