import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/app/app.dart';
import 'package:trackbatch/app/app_dependencies.dart';
import 'package:trackbatch/features/bill_import/data/bill_file_reader.dart';
import 'package:trackbatch/features/bill_import/data/ocr/ocr_engine.dart';
import 'package:trackbatch/features/presence/data/presence_reporter.dart';
import 'package:trackbatch/features/site/data/chat_repository.dart';

import 'fakes.dart';

const mobileSize = Size(390, 844);
const desktopSize = Size(1280, 900);

Future<void> pumpTrackApp(
  WidgetTester tester, {
  required FakeBrowser browser,
  required FakeTrackingRepository repository,
  Size size = desktopSize,
  OcrEngine? ocrEngine,
  ChatRepository? chatRepository,
  PresenceReporter? presence,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    TrackBatchApp(
      dependencies: AppDependencies(
        browser: browser.services,
        trackingRepository: repository,
        fileReader: BillFileReader(
          pdfExtractor: FixturePdfExtractor(),
          ocrEngine: ocrEngine,
        ),
        chatRepository: chatRepository,
        presence: presence,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder get pageScrollable =>
    find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;

Future<void> reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    try {
      await tester.scrollUntilVisible(finder, 250, scrollable: pageScrollable);
    } on StateError {
      await tester.scrollUntilVisible(finder, -250, scrollable: pageScrollable);
    }
  }
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await reveal(tester, finder);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}
