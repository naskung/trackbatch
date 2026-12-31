import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/results/domain/results_filter.dart';

class ResultsFilterCubit extends Cubit<ResultsFilter> {
  ResultsFilterCubit() : super(const ResultsFilter());

  void search(String query) => emit(state.copyWith(query: query));

  void selectSource(String? sourceId) =>
      emit(state.copyWith(sourceId: () => sourceId));

  void selectCarrier(Carrier? carrier) =>
      emit(state.copyWith(carrier: () => carrier));

  void selectGroup(StatusGroup? group) =>
      emit(state.copyWith(group: () => group));

  void selectView(ResultsView view) => emit(state.copyWith(view: view));

  void showPage(String group, int page) =>
      emit(state.copyWith(pages: {...state.pages, group: page}));

  void sourceRemoved(String sourceId) {
    if (state.sourceId == sourceId) {
      emit(state.copyWith(sourceId: () => null));
    } else if (state.pages.containsKey(sourceId)) {
      emit(state.copyWith(pages: {...state.pages}..remove(sourceId)));
    }
  }

  void clearFilters() => emit(ResultsFilter(view: state.view));
}
