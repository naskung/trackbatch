import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trackbatch/features/tracking/data/tracking_repository.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';

enum ServiceInfoStatus { loading, ready, failed }

class ServiceInfoState extends Equatable {
  const ServiceInfoState({required this.status, this.info});

  final ServiceInfoStatus status;
  final ServiceInfo? info;

  bool get trackingConfigured => info?.trackingConfigured ?? false;

  @override
  List<Object?> get props => [status, info];
}

class ServiceInfoCubit extends Cubit<ServiceInfoState> {
  ServiceInfoCubit(this._repository)
    : super(const ServiceInfoState(status: ServiceInfoStatus.loading));

  final TrackingRepository _repository;

  Future<void> load() async {
    emit(ServiceInfoState(status: ServiceInfoStatus.loading, info: state.info));
    try {
      final info = await _repository.fetchServiceInfo();
      emit(ServiceInfoState(status: ServiceInfoStatus.ready, info: info));
    } on Object {
      emit(
        ServiceInfoState(status: ServiceInfoStatus.failed, info: state.info),
      );
    }
  }

  Future<void> refresh() async {
    if (state.status != ServiceInfoStatus.ready) {
      return load();
    }
    try {
      final info = await _repository.fetchServiceInfo();
      if (!isClosed) {
        emit(ServiceInfoState(status: ServiceInfoStatus.ready, info: info));
      }
    } on Object {
      return;
    }
  }
}
