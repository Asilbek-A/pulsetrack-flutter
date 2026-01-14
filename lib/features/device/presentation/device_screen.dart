import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/health_data_provider.dart';
import '../../../core/models/device_capabilities.dart';
import 'qr_scanner_screen.dart';

class DeviceScreen extends StatefulWidget {
  const DeviceScreen({super.key});

  @override
  State<DeviceScreen> createState() => _DeviceScreenState();
}

class _DeviceScreenState extends State<DeviceScreen> {
  bool _bluetoothEnabled = true;

  @override
  void initState() {
    super.initState();
    _checkBluetooth();
  }

  Future<void> _checkBluetooth() async {
    try {
      var state = await FlutterBluePlus.adapterState.first;
      setState(() {
        _bluetoothEnabled = state == BluetoothAdapterState.on;
      });
    } catch (e) {
      print('Bluetooth check error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: HealthDataProvider(),
      child: Scaffold(
        backgroundColor: const Color(0xFF0D1117),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0D1117),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'Qurilmani ulash',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
          ),
          actions: [
            Consumer<HealthDataProvider>(
              builder: (context, provider, _) {
                if (provider.isConnected && provider.batteryLevel != null) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Row(
                      children: [
                        Icon(
                          _getBatteryIcon(provider.batteryLevel!),
                          color: _getBatteryColor(provider.batteryLevel!),
                          size: 20,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${provider.batteryLevel}%',
                          style: TextStyle(
                            color: _getBatteryColor(provider.batteryLevel!),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return const SizedBox();
              },
            ),
          ],
        ),
        body: Consumer<HealthDataProvider>(
          builder: (context, provider, _) {
            return Column(
              children: [
                // Connection status card
                _ConnectionStatusCard(provider: provider),
                
                // Live HR display when connected
                if (provider.isConnected) _LiveHRCard(provider: provider),
                
                // Scan button or results
                Expanded(
                  child: provider.isConnected
                      ? _ConnectedDeviceInfo(provider: provider)
                      : _ScanSection(provider: provider, bluetoothEnabled: _bluetoothEnabled),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  IconData _getBatteryIcon(int level) {
    if (level > 80) return Icons.battery_full;
    if (level > 60) return Icons.battery_6_bar;
    if (level > 40) return Icons.battery_4_bar;
    if (level > 20) return Icons.battery_2_bar;
    return Icons.battery_alert;
  }

  Color _getBatteryColor(int level) {
    if (level > 50) return Colors.green;
    if (level > 20) return Colors.orange;
    return Colors.red;
  }
}

class _ConnectionStatusCard extends StatelessWidget {
  final HealthDataProvider provider;
  const _ConnectionStatusCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: provider.isConnected
              ? [const Color(0xFF1A472A), const Color(0xFF0D1117)]
              : [const Color(0xFF1C2128), const Color(0xFF0D1117)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: provider.isConnected
              ? Colors.green.withOpacity(0.3)
              : Colors.grey.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: provider.isConnected
                  ? Colors.green.withOpacity(0.2)
                  : Colors.grey.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              provider.isConnected ? Icons.watch : Icons.watch_off,
              color: provider.isConnected ? Colors.green : Colors.grey,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  provider.isConnected ? 'Ulangan' : 'Ulanmagan',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: provider.isConnected ? Colors.green : Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  provider.connectedDeviceName ?? 'Qurilmani qidiring',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade400,
                  ),
                ),
              ],
            ),
          ),
          if (provider.isConnected)
            TextButton(
              onPressed: () => provider.disconnect(),
              child: const Text(
                'Uzish',
                style: TextStyle(color: Colors.red),
              ),
            ),
        ],
      ),
    );
  }
}

class _LiveHRCard extends StatelessWidget {
  final HealthDataProvider provider;
  const _LiveHRCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1C2128),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          // HR Circle
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _getHRColor(provider.currentHR),
                width: 3,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.favorite,
                  color: _getHRColor(provider.currentHR),
                  size: 20,
                ),
                Text(
                  '${provider.currentHR}',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: _getHRColor(provider.currentHR),
                  ),
                ),
                const Text(
                  'bpm',
                  style: TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          // HRV and other stats
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _StatItem(
                      label: 'HRV',
                      value: provider.currentHRV != null 
                          ? provider.currentHRV!.clamp(0.0, 100.0).toStringAsFixed(1) 
                          : '--',
                      unit: 'ms',
                    ),
                    _StatItem(
                      label: 'Strain',
                      value: provider.strainScore.toStringAsFixed(1),
                      unit: '',
                    ),
                    _StatItem(
                      label: 'Recovery',
                      value: '${provider.recoveryScore}',
                      unit: '%',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getHRColor(int hr) {
    if (hr == 0) return Colors.grey;
    if (hr < 60) return Colors.blue;
    if (hr < 100) return Colors.green;
    if (hr < 140) return Colors.orange;
    return Colors.red;
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final String unit;

  const _StatItem({
    required this.label,
    required this.value,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
        ),
        const SizedBox(height: 4),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              TextSpan(
                text: unit,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ConnectedDeviceInfo extends StatelessWidget {
  final HealthDataProvider provider;
  const _ConnectedDeviceInfo({required this.provider});

  @override
  Widget build(BuildContext context) {
    final caps = provider.capabilities;
    
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Device Capabilities
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1C2128),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.checklist, color: Color(0xFF00E0FF), size: 16),
                    const SizedBox(width: 8),
                    const Text(
                      'QURILMA IMKONIYATLARI',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 11,
                        letterSpacing: 2,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${caps.featureCount} ta',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.green,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (caps.hasHeartRate) _CapabilityChip(label: 'HR', icon: Icons.favorite, color: Colors.red),
                    if (caps.hasHRV) _CapabilityChip(label: 'HRV', icon: Icons.show_chart, color: Colors.purple),
                    if (caps.hasSpO2) _CapabilityChip(label: 'SpO2', icon: Icons.air, color: Colors.blue),
                    if (caps.hasTemperature) _CapabilityChip(label: 'Temp', icon: Icons.thermostat, color: Colors.orange),
                    if (caps.hasSteps) _CapabilityChip(label: 'Steps', icon: Icons.directions_walk, color: Colors.green),
                    if (caps.hasCalories) _CapabilityChip(label: 'Calories', icon: Icons.local_fire_department, color: Colors.deepOrange),
                    if (caps.hasSleep) _CapabilityChip(label: 'Sleep', icon: Icons.bedtime, color: Colors.indigo),
                    if (caps.hasStress) _CapabilityChip(label: 'Stress', icon: Icons.psychology, color: Colors.amber),
                    if (caps.hasRespiratoryRate) _CapabilityChip(label: 'Resp', icon: Icons.waves, color: Colors.teal),
                    if (caps.hasBloodPressure) _CapabilityChip(label: 'BP', icon: Icons.monitor_heart, color: Colors.pink),
                    if (caps.hasECG) _CapabilityChip(label: 'ECG', icon: Icons.monitor, color: Colors.cyan),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          
          // HR History
          const Text(
            'HR Tarix',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1C2128),
                borderRadius: BorderRadius.circular(12),
              ),
              child: provider.hrHistory.isEmpty
                  ? const Center(
                      child: Text(
                        'HR ma\'lumotlari kutilmoqda...',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : _HRChart(readings: provider.hrHistory),
            ),
          ),
          const SizedBox(height: 16),
          // Zone distribution
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1C2128),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'HR Zonalari',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                _ZoneBar(zone: 1, label: 'Zone 1 (50-60%)', color: Colors.grey),
                _ZoneBar(zone: 2, label: 'Zone 2 (60-70%)', color: Colors.blue),
                _ZoneBar(zone: 3, label: 'Zone 3 (70-80%)', color: Colors.green),
                _ZoneBar(zone: 4, label: 'Zone 4 (80-90%)', color: Colors.orange),
                _ZoneBar(zone: 5, label: 'Zone 5 (90-100%)', color: Colors.red),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CapabilityChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  const _CapabilityChip({
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _HRChart extends StatelessWidget {
  final List readings;
  const _HRChart({required this.readings});

  @override
  Widget build(BuildContext context) {
    // Simple HR visualization
    return CustomPaint(
      painter: _HRChartPainter(readings: readings),
      size: Size.infinite,
    );
  }
}

class _HRChartPainter extends CustomPainter {
  final List readings;
  _HRChartPainter({required this.readings});

  @override
  void paint(Canvas canvas, Size size) {
    if (readings.isEmpty) return;

    // Get last 60 readings
    var data = readings.length > 60 ? readings.sublist(readings.length - 60) : readings;
    
    // Find min/max
    int minHR = 40;
    int maxHR = 180;
    
    // Draw line
    final paint = Paint()
      ..color = Colors.red.shade400
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    
    for (int i = 0; i < data.length; i++) {
      double x = (i / (data.length - 1)) * size.width;
      double y = size.height - ((data[i].bpm - minHR) / (maxHR - minHR)) * size.height;
      
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    
    canvas.drawPath(path, paint);
    
    // Draw current HR dot
    if (data.isNotEmpty) {
      double lastX = size.width;
      double lastY = size.height - ((data.last.bpm - minHR) / (maxHR - minHR)) * size.height;
      
      canvas.drawCircle(
        Offset(lastX, lastY),
        4,
        Paint()..color = Colors.red,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _ZoneBar extends StatelessWidget {
  final int zone;
  final String label;
  final Color color;

  const _ZoneBar({
    required this.zone,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanSection extends StatefulWidget {
  final HealthDataProvider provider;
  final bool bluetoothEnabled;

  const _ScanSection({required this.provider, required this.bluetoothEnabled});

  @override
  State<_ScanSection> createState() => _ScanSectionState();
}

class _ScanSectionState extends State<_ScanSection> {
  String? _targetMacAddress;
  bool _autoConnecting = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.bluetoothEnabled) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.bluetooth_disabled, size: 60, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'Bluetooth o\'chirilgan',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              'Qurilmani ulash uchun Bluetooth-ni yoqing',
              style: TextStyle(color: Colors.grey.shade400, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // QR Scan and Bluetooth Scan buttons
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // QR Code Scan Button
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _autoConnecting ? null : () => _scanQRCode(context),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('QR Skan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E0FF),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Bluetooth Scan Button
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: widget.provider.isScanning || _autoConnecting
                      ? widget.provider.stopScan 
                      : widget.provider.startScan,
                  icon: widget.provider.isScanning || _autoConnecting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.bluetooth_searching),
                  label: Text(widget.provider.isScanning ? 'To\'xtatish' : 'Qidirish'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF238636),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        
        // Auto-connect status
        if (_autoConnecting && _targetMacAddress != null)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF00E0FF).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF00E0FF).withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00E0FF)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Avtomatik ulanish...',
                        style: TextStyle(
                          color: Color(0xFF00E0FF),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'MAC: $_targetMacAddress',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade400,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.grey, size: 20),
                  onPressed: _cancelAutoConnect,
                ),
              ],
            ),
          ),
        
        // Device list
        Expanded(
          child: widget.provider.scanResults.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1C2128),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          Icons.watch,
                          size: 60,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        widget.provider.isScanning
                            ? 'Qidirilmoqda...'
                            : 'Qurilmani ulash',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'QR kod bilan tez ulaning yoki\nqo\'lda qidiring',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Supported devices
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          _SupportedDeviceChip(label: 'Huawei'),
                          _SupportedDeviceChip(label: 'Xiaomi'),
                          _SupportedDeviceChip(label: 'Amazfit'),
                          _SupportedDeviceChip(label: 'Samsung'),
                          _SupportedDeviceChip(label: 'Fitbit'),
                          _SupportedDeviceChip(label: 'Garmin'),
                        ],
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: widget.provider.scanResults.length,
                  itemBuilder: (context, index) {
                    final device = widget.provider.scanResults[index].device;
                    final rssi = widget.provider.scanResults[index].rssi;
                    final isTarget = _targetMacAddress != null && 
                        device.remoteId.toString().toUpperCase() == _targetMacAddress;
                    
                    return _DeviceListItem(
                      device: device,
                      rssi: rssi,
                      isHighlighted: isTarget,
                      onTap: () => _connectToDevice(context, widget.provider, device),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _scanQRCode(BuildContext context) async {
    final result = await Navigator.push<DeviceQRData>(
      context,
      MaterialPageRoute(builder: (_) => const QRScannerScreen()),
    );

    if (result != null && mounted) {
      print('QR Result: $result');
      
      if (result.hasMacAddress) {
        // Start auto-connect process
        setState(() {
          _targetMacAddress = result.macAddress;
          _autoConnecting = true;
        });
        
        // Show snackbar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${result.deviceName ?? "Qurilma"} qidirilmoqda...'),
            backgroundColor: const Color(0xFF00E0FF),
            duration: const Duration(seconds: 2),
          ),
        );
        
        // Start scanning and auto-connect
        _startAutoConnect(result);
      } else {
        // Show dialog with raw data
        _showQRResultDialog(context, result);
      }
    }
  }

  Future<void> _startAutoConnect(DeviceQRData qrData) async {
    // Start scanning
    await widget.provider.startScan();
    
    // Wait for scan results and check for target device
    int attempts = 0;
    String _normalizeMac(String mac) => mac
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-F0-9]'), '');

    final targetMacNormalized = _normalizeMac(qrData.macAddress ?? '');
    final targetNameNormalized = (qrData.deviceName ?? '')
        .toLowerCase()
        .replaceAll(' ', '')
        .replaceAll('-', '')
        .replaceAll('_', '');

    while (_autoConnecting && attempts < 45) { // 45 seconds max
      await Future.delayed(const Duration(seconds: 1));
      attempts++;
      
      // Check if target device is found
      for (var result in widget.provider.scanResults) {
        final deviceMacNormalized = _normalizeMac(result.device.remoteId.toString());
        final deviceNameNormalized = result.device.platformName
            .toLowerCase()
            .replaceAll(' ', '')
            .replaceAll('-', '')
            .replaceAll('_', '');

        if (deviceMacNormalized.isEmpty || targetMacNormalized.isEmpty) continue;

        final bool match = deviceMacNormalized == targetMacNormalized ||
            deviceMacNormalized.contains(targetMacNormalized) ||
            targetMacNormalized.contains(deviceMacNormalized);

        final bool nameMatch = targetNameNormalized.isNotEmpty &&
            deviceNameNormalized.contains(targetNameNormalized);

        if (match || nameMatch) {
          // Found! Connect automatically
          if (mounted) {
            setState(() => _autoConnecting = false);
            _connectToDevice(context, widget.provider, result.device);
            return;
          }
        }
      }
    }
    
    // Timeout - device not found
    if (mounted && _autoConnecting) {
      setState(() {
        _autoConnecting = false;
        _targetMacAddress = null;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Qurilma topilmadi. Qurilma yaqinda va yoqilganligini tekshiring.'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  void _cancelAutoConnect() {
    setState(() {
      _autoConnecting = false;
      _targetMacAddress = null;
    });
    widget.provider.stopScan();
  }

  void _showQRResultDialog(BuildContext context, DeviceQRData result) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C2128),
        title: const Row(
          children: [
            Icon(Icons.qr_code, color: Color(0xFF00E0FF)),
            SizedBox(width: 8),
            Text('QR Kod', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ma\'lumot topildi:',
              style: TextStyle(color: Colors.grey.shade400),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0D1117),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                result.rawData,
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'monospace',
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'MAC manzil topilmadi. Qo\'lda qidirish orqali ulaning.',
              style: TextStyle(color: Colors.orange.shade300, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              widget.provider.startScan();
            },
            icon: const Icon(Icons.bluetooth_searching, size: 18),
            label: const Text('Qidirish'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF238636),
            ),
          ),
        ],
      ),
    );
  }

  void _connectToDevice(BuildContext context, HealthDataProvider provider, BluetoothDevice device) async {
    // Show connecting dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C2128),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00E0FF)),
            ),
            const SizedBox(height: 16),
            Text(
              '${device.platformName} ga ulanmoqda...',
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );

    bool success = await provider.connectToDevice(device);
    
    // Clear auto-connect state
    if (!mounted) return;
    setState(() {
      _autoConnecting = false;
      _targetMacAddress = null;
    });
    
    if (context.mounted) {
      Navigator.pop(context); // Close dialog
      
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Text('${device.platformName} ulandi!'),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${device.platformName} ga ulanib bo\'lmadi'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

class _SupportedDeviceChip extends StatelessWidget {
  final String label;
  const _SupportedDeviceChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1C2128),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: Colors.grey.shade400,
        ),
      ),
    );
  }
}

class _DeviceListItem extends StatelessWidget {
  final BluetoothDevice device;
  final int rssi;
  final VoidCallback onTap;
  final bool isHighlighted;

  const _DeviceListItem({
    required this.device,
    required this.rssi,
    required this.onTap,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isHighlighted 
            ? const Color(0xFF00E0FF).withOpacity(0.1) 
            : const Color(0xFF1C2128),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isHighlighted 
              ? const Color(0xFF00E0FF) 
              : Colors.grey.withOpacity(0.2),
          width: isHighlighted ? 2 : 1,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isHighlighted
                ? const Color(0xFF00E0FF).withOpacity(0.2)
                : const Color(0xFF238636).withOpacity(0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.watch,
            color: isHighlighted ? const Color(0xFF00E0FF) : const Color(0xFF238636),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                device.platformName.isNotEmpty ? device.platformName : 'Unknown Device',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (isHighlighted)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF00E0FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'QR',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Text(
          device.remoteId.toString(),
          style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SignalIcon(rssi: rssi),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right, 
              color: isHighlighted ? const Color(0xFF00E0FF) : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}

class _SignalIcon extends StatelessWidget {
  final int rssi;
  const _SignalIcon({required this.rssi});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    
    if (rssi > -60) {
      color = Colors.green;
      icon = Icons.signal_cellular_4_bar;
    } else if (rssi > -70) {
      color = Colors.green.shade300;
      icon = Icons.signal_cellular_alt;
    } else if (rssi > -80) {
      color = Colors.orange;
      icon = Icons.signal_cellular_alt_2_bar;
    } else {
      color = Colors.red;
      icon = Icons.signal_cellular_alt_1_bar;
    }
    
    return Icon(icon, color: color, size: 20);
  }
}
