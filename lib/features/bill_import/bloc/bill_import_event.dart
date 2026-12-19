import 'package:equatable/equatable.dart';
import 'package:trackbatch/core/browser/picked_file.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';

sealed class BillImportEvent extends Equatable {
  const BillImportEvent();

  @override
  List<Object?> get props => [];
}

class BillFilesAdded extends BillImportEvent {
  const BillFilesAdded(this.files);

  final List<PickedFile> files;

  @override
  List<Object?> get props => [files];
}

class TrackingNumbersTyped extends BillImportEvent {
  const TrackingNumbersTyped(this.numbers, {this.carrier});

  final List<String> numbers;
  final Carrier? carrier;

  @override
  List<Object?> get props => [numbers, carrier];
}

class BillSourceRemoved extends BillImportEvent {
  const BillSourceRemoved(this.sourceId);

  final String sourceId;

  @override
  List<Object?> get props => [sourceId];
}

class ExcelSheetSelected extends BillImportEvent {
  const ExcelSheetSelected(this.sourceId, this.sheetIndex);

  final String sourceId;
  final int sheetIndex;

  @override
  List<Object?> get props => [sourceId, sheetIndex];
}

class ExcelMappingChanged extends BillImportEvent {
  const ExcelMappingChanged(this.sourceId, this.mapping);

  final String sourceId;
  final ExcelMapping mapping;

  @override
  List<Object?> get props => [sourceId, mapping];
}

class ParcelEntryEdited extends BillImportEvent {
  const ParcelEntryEdited({
    required this.entryId,
    required this.trackingNumber,
    required this.carrier,
  });

  final String entryId;
  final String trackingNumber;
  final Carrier carrier;

  @override
  List<Object?> get props => [entryId, trackingNumber, carrier];
}

class ParcelCarrierChosen extends BillImportEvent {
  const ParcelCarrierChosen({required this.entryId, required this.carrier});

  final String entryId;
  final Carrier carrier;

  @override
  List<Object?> get props => [entryId, carrier];
}

class ParcelEntryRemoved extends BillImportEvent {
  const ParcelEntryRemoved(this.entryId);

  final String entryId;

  @override
  List<Object?> get props => [entryId];
}

class ImportNoticesDismissed extends BillImportEvent {
  const ImportNoticesDismissed();
}

class ImportCleared extends BillImportEvent {
  const ImportCleared();
}
