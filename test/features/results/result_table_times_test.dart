import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/l10n/app_formats.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/domain/parcel_entry.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/results/widgets/result_row_views.dart';
import 'package:trackbatch/features/tracking/bloc/tracking_check_state.dart';
import 'package:trackbatch/features/tracking/domain/shipment_status.dart';
import 'package:trackbatch/features/tracking/domain/tracking_result.dart';
import 'package:trackbatch/l10n/generated/app_localizations.dart';

const _number = 'TH10009SYN0008B';
final _year = DateTime.now().year;
final _eventTime = DateTime(_year, 11, 28, 20, 48);
final _checkedAt = DateTime(_year, 12, 26, 20, 8);

final _row = ResultRow(
  entry: const ParcelEntry(
    id: 'e',
    sourceId: 's',
    trackingNumber: _number,
    originalText: _number,
    carrier: Carrier.flash,
    recipient: 'ลูกค้าทดสอบ',
  ),
  source: const BillSource(id: 's', fileName: 'a.pdf', kind: SourceKind.pdf),
  record: TrackingRecord(
    phase: TrackingPhase.done,
    result: TrackingResult(
      carrier: Carrier.flash,
      trackingNumber: _number,
      ok: true,
      status: ShipmentStatus.delivered,
      events: [TrackingEvent(description: 'x', time: _eventTime)],
      checkedAt: _checkedAt,
    ),
  ),
  duplicateCount: 1,
);

Future<void> _pump(
  WidgetTester tester,
  AppLanguage language,
  double tableWidth, {
  required bool showSource,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(tableWidth, 400);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: language.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Column(
          children: [
            ResultsTableHeader(showSource: showSource),
            ResultTableRow(
              row: _row,
              order: 1,
              showSource: showSource,
              formats: AppFormats(language),
              onTap: () {},
              onOpenCarrier: () {},
              onCheckInSite: () {},
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    final loader = FontLoader(AppTheme.fontFamily);
    for (final weight in ['Regular', 'SemiBold']) {
      final bytes =
          File('assets/fonts/IBMPlexSansThai-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  });

  void expectWholeOnOneLine(WidgetTester tester, String text) {
    final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
    expect(paragraph.didExceedMaxLines, isFalse, reason: text);
    expect(
      paragraph.getMaxIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(paragraph.constraints.maxWidth),
      reason: text,
    );
  }

  for (final language in AppLanguage.values) {
    final formats = AppFormats(language);
    for (final showSource in [false, true]) {
      testWidgets('times and the tracking number stay on one line in the full '
          'table in ${language.code}, source column: $showSource', (
        tester,
      ) async {
        await _pump(tester, language, 1118, showSource: showSource);
        expect(tester.takeException(), isNull);
        expectWholeOnOneLine(tester, formats.dateTime(_eventTime));
        expectWholeOnOneLine(tester, formats.dateTime(_checkedAt));
        expectWholeOnOneLine(tester, _number);
      });

      testWidgets('a narrow table shows short times on one line in '
          '${language.code}, source column: $showSource', (tester) async {
        for (final width in [858.0, 960.0]) {
          await _pump(tester, language, width, showSource: showSource);
          expect(tester.takeException(), isNull);
          expectWholeOnOneLine(tester, formats.shortDateTime(_eventTime));
          expectWholeOnOneLine(tester, formats.shortDateTime(_checkedAt));
        }
      });
    }
  }
}
