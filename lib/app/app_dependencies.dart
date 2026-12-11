import 'package:http/http.dart' as http;
import 'package:trackbatch/core/browser/browser_services.dart';
import 'package:trackbatch/core/browser/browser_services_factory.dart';
import 'package:trackbatch/features/bill_import/data/bill_file_reader.dart';
import 'package:trackbatch/features/bill_import/data/ocr/ocr_engine.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_text_extractor.dart';
import 'package:trackbatch/features/presence/data/presence_reporter.dart';
import 'package:trackbatch/features/site/data/chat_repository.dart';
import 'package:trackbatch/features/tracking/data/http_tracking_repository.dart';
import 'package:trackbatch/features/tracking/data/tracking_repository.dart';

class AppDependencies {
  const AppDependencies({
    required this.browser,
    required this.trackingRepository,
    required this.fileReader,
    this.presence,
    this.chatRepository,
    this.maxFileMb = defaultMaxFileMb,
  });

  factory AppDependencies.create() {
    final client = http.Client();
    return AppDependencies(
      browser: createBrowserServices(
        maxFileBytes: defaultMaxFileMb * 1024 * 1024,
      ),
      trackingRepository: HttpTrackingRepository(
        client: client,
        baseUri: Uri.base,
      ),
      fileReader: BillFileReader(
        pdfExtractor: createPdfTextExtractor(),
        ocrEngine: createOcrEngine(),
      ),
      presence: PresenceReporter(client: client, baseUri: Uri.base),
      chatRepository: HttpChatRepository(client: client, baseUri: Uri.base),
    );
  }

  static const defaultMaxFileMb = 25;

  final BrowserServices browser;
  final TrackingRepository trackingRepository;
  final BillFileReader fileReader;
  final PresenceReporter? presence;
  final ChatRepository? chatRepository;
  final int maxFileMb;
}
