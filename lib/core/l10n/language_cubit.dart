import 'package:flutter_bloc/flutter_bloc.dart';

import '../browser/browser_services.dart';
import 'app_language.dart';

class LanguageCubit extends Cubit<AppLanguage> {
  LanguageCubit(this._preference)
    : super(AppLanguage.fromCode(_preference.read())) {
    _preference.save(state.code);
  }

  final LanguagePreference _preference;

  void select(AppLanguage language) {
    _preference.save(language.code);
    emit(language);
  }
}
