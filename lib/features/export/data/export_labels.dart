import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';

class ExportLabels {
  const ExportLabels({
    required this.number,
    required this.bill,
    required this.page,
    required this.trackingNumber,
    required this.recipient,
    required this.carrier,
    required this.billLabel,
    required this.status,
    required this.detail,
    required this.eventTime,
    required this.checkedAt,
    required this.note,
    required this.removedRow,
    required this.manualSource,
    required this.carrierName,
    required this.statusOf,
    required this.detailOf,
    required this.noteOf,
    required this.formatTime,
  });

  final String number;
  final String bill;
  final String page;
  final String trackingNumber;
  final String recipient;
  final String carrier;
  final String billLabel;
  final String status;
  final String detail;
  final String eventTime;
  final String checkedAt;
  final String note;
  final String removedRow;
  final String manualSource;
  final String Function(Carrier carrier, String? label) carrierName;
  final String Function(ResultRow row) statusOf;
  final String Function(ResultRow row) detailOf;
  final String Function(ResultRow row) noteOf;
  final String Function(DateTime time) formatTime;
}
