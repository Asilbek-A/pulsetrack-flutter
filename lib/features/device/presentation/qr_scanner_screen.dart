import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// QR Scanner Screen - Qurilma QR kodini skanerlash
class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  MobileScannerController? _controller;
  bool _isScanned = false;
  bool _torchEnabled = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isScanned) return;
    
    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      if (barcode.rawValue != null) {
        setState(() => _isScanned = true);
        
        // Parse QR code data
        final qrData = _parseQRCode(barcode.rawValue!);
        
        // Return result
        Navigator.pop(context, qrData);
        break;
      }
    }
  }

  /// Parse QR code to extract device info
  DeviceQRData? _parseQRCode(String rawValue) {
    print('QR Code scanned: $rawValue');
    
    // Common QR formats for fitness devices:
    // 1. MAC address: "XX:XX:XX:XX:XX:XX"
    // 2. URL with MAC: "https://device.com/pair?mac=XX:XX:XX:XX:XX:XX"
    // 3. JSON: {"mac": "XX:XX:XX:XX:XX:XX", "name": "Device Name"}
    // 4. Custom format: "HUAWEI_BAND_XX:XX:XX:XX:XX:XX"
    
    String? macAddress;
    String? deviceName;
    String? deviceType;

    // Try parse URL query params (mac or n=name)
    try {
      final uri = Uri.tryParse(rawValue);
      if (uri != null && uri.hasQuery) {
        final qp = uri.queryParameters;
        if (macAddress == null && qp.containsKey('mac')) {
          macAddress = qp['mac']?.toUpperCase();
        }
        if (deviceName == null && qp.containsKey('n')) {
          deviceName = Uri.decodeComponent(qp['n']!);
        }
      }
    } catch (_) {}

    // Try to extract MAC address
    final macRegex = RegExp(r'([0-9A-Fa-f]{2}[:-]){5}([0-9A-Fa-f]{2})');
    final macMatch = macRegex.firstMatch(rawValue);
    if (macMatch != null) {
      macAddress = macMatch.group(0)?.toUpperCase().replaceAll('-', ':');
    }

    // Try to parse as JSON
    if (rawValue.startsWith('{')) {
      try {
        // Simple JSON parsing
        if (rawValue.contains('"mac"')) {
          final macJsonRegex = RegExp(r'"mac"\s*:\s*"([^"]+)"');
          final match = macJsonRegex.firstMatch(rawValue);
          macAddress = match?.group(1)?.toUpperCase();
        }
        if (rawValue.contains('"name"')) {
          final nameJsonRegex = RegExp(r'"name"\s*:\s*"([^"]+)"');
          final match = nameJsonRegex.firstMatch(rawValue);
          deviceName = match?.group(1);
        }
      } catch (e) {
        print('JSON parse error: $e');
      }
    }

    // Try to extract device name from raw value
    if (deviceName == null) {
      if (rawValue.toLowerCase().contains('huawei')) {
        deviceName = 'Huawei Band';
        deviceType = 'huawei';
      } else if (rawValue.toLowerCase().contains('mi') || rawValue.toLowerCase().contains('xiaomi')) {
        deviceName = 'Mi Band';
        deviceType = 'xiaomi';
      } else if (rawValue.toLowerCase().contains('amazfit')) {
        deviceName = 'Amazfit';
        deviceType = 'amazfit';
      } else if (rawValue.toLowerCase().contains('fitbit')) {
        deviceName = 'Fitbit';
        deviceType = 'fitbit';
      } else if (rawValue.toLowerCase().contains('garmin')) {
        deviceName = 'Garmin';
        deviceType = 'garmin';
      } else if (rawValue.toLowerCase().contains('samsung') || rawValue.toLowerCase().contains('galaxy')) {
        deviceName = 'Samsung Galaxy';
        deviceType = 'samsung';
      }
    }

    // If we found a MAC address, return the data
    if (macAddress != null) {
      return DeviceQRData(
        macAddress: macAddress,
        deviceName: deviceName,
        deviceType: deviceType,
        rawData: rawValue,
      );
    }

    // If no MAC but has device info, still return
    if (deviceName != null || deviceType != null) {
      return DeviceQRData(
        macAddress: null,
        deviceName: deviceName,
        deviceType: deviceType,
        rawData: rawValue,
      );
    }

    // Return raw data for manual handling
    return DeviceQRData(
      macAddress: null,
      deviceName: null,
      deviceType: null,
      rawData: rawValue,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'QR Kodni Skanerlang',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _torchEnabled ? Icons.flash_on : Icons.flash_off,
              color: _torchEnabled ? Colors.yellow : Colors.white,
            ),
            onPressed: () {
              setState(() => _torchEnabled = !_torchEnabled);
              _controller?.toggleTorch();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Camera preview
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          
          // Overlay with scan area
          _ScanOverlay(),
          
          // Instructions
          Positioned(
            bottom: 100,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.qr_code_scanner, color: Colors.white, size: 32),
                      SizedBox(height: 8),
                      Text(
                        'Qurilma qutisidagi yoki\nilovadagi QR kodni skanerlang',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                TextButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.bluetooth_searching, color: Colors.white70),
                  label: const Text(
                    'QR kodsiz qidirish',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanOverlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final scanAreaSize = size.width * 0.7;
    
    return Stack(
      children: [
        // Dark overlay
        ColorFiltered(
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.5),
            BlendMode.srcOut,
          ),
          child: Stack(
            children: [
              Container(
                decoration: const BoxDecoration(
                  color: Colors.black,
                  backgroundBlendMode: BlendMode.dstOut,
                ),
              ),
              Center(
                child: Container(
                  width: scanAreaSize,
                  height: scanAreaSize,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ],
          ),
        ),
        
        // Scan area border
        Center(
          child: Container(
            width: scanAreaSize,
            height: scanAreaSize,
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFF00E0FF), width: 2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Stack(
              children: [
                // Corner decorations
                Positioned(
                  top: 0,
                  left: 0,
                  child: _CornerDecoration(corner: Corner.topLeft),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: _CornerDecoration(corner: Corner.topRight),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  child: _CornerDecoration(corner: Corner.bottomLeft),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: _CornerDecoration(corner: Corner.bottomRight),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

enum Corner { topLeft, topRight, bottomLeft, bottomRight }

class _CornerDecoration extends StatelessWidget {
  final Corner corner;
  const _CornerDecoration({required this.corner});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 30,
      child: CustomPaint(
        painter: _CornerPainter(corner: corner),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  final Corner corner;
  _CornerPainter({required this.corner});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF00E0FF)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    
    switch (corner) {
      case Corner.topLeft:
        path.moveTo(0, size.height);
        path.lineTo(0, 0);
        path.lineTo(size.width, 0);
        break;
      case Corner.topRight:
        path.moveTo(0, 0);
        path.lineTo(size.width, 0);
        path.lineTo(size.width, size.height);
        break;
      case Corner.bottomLeft:
        path.moveTo(0, 0);
        path.lineTo(0, size.height);
        path.lineTo(size.width, size.height);
        break;
      case Corner.bottomRight:
        path.moveTo(size.width, 0);
        path.lineTo(size.width, size.height);
        path.lineTo(0, size.height);
        break;
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// QR Code parsed data
class DeviceQRData {
  final String? macAddress;
  final String? deviceName;
  final String? deviceType;
  final String rawData;

  DeviceQRData({
    this.macAddress,
    this.deviceName,
    this.deviceType,
    required this.rawData,
  });

  bool get hasMacAddress => macAddress != null && macAddress!.isNotEmpty;
  
  @override
  String toString() {
    return 'DeviceQRData(mac: $macAddress, name: $deviceName, type: $deviceType)';
  }
}

