part of 'device_bloc.dart';

class DeviceState extends Equatable {
  final bool scanning;
  final List<BluetoothDevice> devices;
  final String? connectedId;
  final String? connectingId;

  const DeviceState({
    required this.scanning,
    required this.devices,
    required this.connectedId,
    required this.connectingId,
  });

  const DeviceState.initial()
      : scanning = false,
        devices = const [],
        connectedId = null,
        connectingId = null;

  DeviceState copyWith({
    bool? scanning,
    List<BluetoothDevice>? devices,
    String? connectedId,
    String? connectingId,
  }) {
    return DeviceState(
      scanning: scanning ?? this.scanning,
      devices: devices ?? this.devices,
      connectedId: connectedId ?? this.connectedId,
      connectingId: connectingId ?? this.connectingId,
    );
  }

  @override
  List<Object?> get props => [scanning, devices, connectedId, connectingId];
}


