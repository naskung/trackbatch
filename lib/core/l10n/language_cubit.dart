import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trackbatch/core/browser/browser_services.dart';
import 'package:trackbatch/core/l10n/app_language.dart';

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
