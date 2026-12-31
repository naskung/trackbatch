import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/features/bill_import/bloc/bill_import_state.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/domain/parcel_entry.dart';
import 'package:trackbatch/features/results/bloc/results_filter_cubit.dart';
import 'package:trackbatch/features/results/domain/result_page.dart';
import 'package:trackbatch/features/results/domain/result_selectors.dart';
import 'package:trackbatch/features/results/domain/results_filter.dart';
import 'package:trackbatch/features/tracking/bloc/tracking_check_state.dart';

List<int> numbers(int count) => [for (var i = 1; i <= count; i++) i];

void main() {
  group('ResultPage', () {
    test('keeps up to 25 rows on one page', () {
      final empty = ResultPage.of(const <int>[], 3);
      expect((empty.from, empty.to, empty.count), (0, 0, 1));
      expect(empty.isSplit, isFalse);
      final full = ResultPage.of(numbers(25), 0);
      expect(full.items, numbers(25));
      expect((full.from, full.to, full.isSplit), (1, 25, false));
    });

    test('splits longer lists and counts the rows shown', () {
      final first = ResultPage.of(numbers(26), 0);
      expect((first.from, first.to, first.count), (1, 25, 2));
      final second = ResultPage.of(numbers(26), 1);
      expect(second.items, [26]);
      expect((second.from, second.to, second.total), (26, 26, 26));
      final all = numbers(100);
      expect([
        for (var page = 0; page < 4; page++) ...ResultPage.of(all, page).items,
      ], all);
      final last = ResultPage.of(all, 3);
      expect((last.from, last.to, last.count), (76, 100, 4));
    });

    test('falls back to the nearest page when the list gets shorter', () {
      expect(ResultPage.of(numbers(30), 9).index, 1);
      expect(ResultPage.of(numbers(3), 9).items, [1, 2, 3]);
      expect(ResultPage.of(numbers(30), -1).index, 0);
    });
  });

  group('pages per bill', () {
    const imports = [('a', 30), ('b', 60)];
    final rows = buildResultRows(
      BillImportState(
        sources: [
          for (final (id, _) in imports)
            BillSource(id: id, fileName: '$id.xlsx', kind: SourceKind.excel),
        ],
        entries: [
          for (final (id, count) in imports)
            for (final number in numbers(count))
              ParcelEntry(
                id: '$id$number',
                sourceId: id,
                trackingNumber: 'TH9000${id}SYN$number'.toUpperCase(),
                originalText: '',
                carrier: number.isEven ? Carrier.flash : Carrier.kex,
              ),
        ],
      ),
      const TrackingCheckState(),
    );

    test('each bill has its own page and a new filter starts at the first', () {
      final cubit =
          ResultsFilterCubit()
            ..showPage('a', 1)
            ..showPage('b', 2);
      expect((cubit.state.pageOf('a'), cubit.state.pageOf('b')), (1, 2));
      for (final change in [
        () => cubit.search('TH'),
        () => cubit.selectSource('a'),
        () => cubit.selectCarrier(Carrier.flash),
        () => cubit.selectView(ResultsView.combined),
        cubit.clearFilters,
      ]) {
        cubit.showPage('b', 2);
        change();
        expect(cubit.state.pageOf('b'), 0);
      }
    });

    test('removing a bill forgets only its own page', () {
      final cubit =
          ResultsFilterCubit()
            ..showPage('a', 1)
            ..showPage('b', 2)
            ..sourceRemoved('a');
      expect(cubit.state.pages, {'b': 2});
    });

    test('several bills start as one list, a single bill keeps its header', () {
      const filter = ResultsFilter(query: 'TH', pages: {'a': 2});
      expect(filter.view, ResultsView.combined);
      expect(filter.forBills(2), filter);
      expect(filter.forBills(1).view, ResultsView.bySource);
      expect(filter.forBills(1).query, 'TH');
      expect(filter.forBills(1).pageOf('a'), 2);
      const apart = ResultsFilter(view: ResultsView.bySource);
      expect(apart.forBills(2), apart);
    });

    test('finds the page of a row in the list being shown', () {
      const bySource = ResultsFilter(view: ResultsView.bySource);
      expect(pageOfEntry(rows, bySource, 'a25'), (group: 'a', page: 0));
      expect(pageOfEntry(rows, bySource, 'a26'), (group: 'a', page: 1));
      expect(pageOfEntry(rows, bySource, 'b60'), (group: 'b', page: 2));
      const combined = ResultsFilter();
      expect(pageOfEntry(rows, combined, 'b60'), (
        group: ResultsFilter.combinedGroup,
        page: 3,
      ));
      const flash = ResultsFilter(
        carrier: Carrier.flash,
        view: ResultsView.bySource,
      );
      expect(pageOfEntry(rows, flash, 'b60'), (group: 'b', page: 1));
      expect(pageOfEntry(rows, flash, 'b59'), isNull);
    });
  });
}
