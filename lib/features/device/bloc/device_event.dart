part of 'device_bloc.dart';

abstract class DeviceEvent extends Equatable {
  const DeviceEvent();

  @override
  List<Object?> get props => [];
}

class DeviceStartScan extends DeviceEvent {
  const DeviceStartScan();
}

class DeviceConnectRequested extends DeviceEvent {
  final BluetoothDevice device;

  const DeviceConnectRequested(this.device);

  @override
  List<Object?> get props => [device.remoteId];
}


