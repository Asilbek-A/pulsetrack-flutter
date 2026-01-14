import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

part 'device_event.dart';
part 'device_state.dart';

class DeviceBloc extends Bloc<DeviceEvent, DeviceState> {
  DeviceBloc() : super(const DeviceState.initial()) {
    on<DeviceStartScan>(_onStartScan);
    on<DeviceConnectRequested>(_onConnectRequested);
  }

  Future<void> _onStartScan(
    DeviceStartScan event,
    Emitter<DeviceState> emit,
  ) async {
    emit(state.copyWith(scanning: true, devices: []));

    FlutterBluePlus.startScan(timeout: const Duration(seconds: 5));

    final List<BluetoothDevice> found = [];

    FlutterBluePlus.scanResults.listen((results) {
      for (final r in results) {
        final device = r.device;
        if (!found.any((d) => d.remoteId == device.remoteId)) {
          found.add(device);
        }
      }
      emit(state.copyWith(devices: List.from(found)));
    });

    await Future.delayed(const Duration(seconds: 5));
    FlutterBluePlus.stopScan();
    emit(state.copyWith(scanning: false));
  }

  Future<void> _onConnectRequested(
    DeviceConnectRequested event,
    Emitter<DeviceState> emit,
  ) async {
    emit(state.copyWith(connectingId: event.device.remoteId.str));

    try {
      await event.device.connect(timeout: const Duration(seconds: 10));
      emit(
        state.copyWith(
          connectedId: event.device.remoteId.str,
          connectingId: null,
        ),
      );
    } catch (_) {
      emit(state.copyWith(connectingId: null));
    }
  }
}


