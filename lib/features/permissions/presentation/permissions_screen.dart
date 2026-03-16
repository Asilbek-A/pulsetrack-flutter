import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  bool _isRequesting = false;
  
  Map<String, PermissionStatus> _permissionStatuses = {
    'location': PermissionStatus.denied,
    'bluetooth': PermissionStatus.denied,
    'notification': PermissionStatus.denied,
  };

  @override
  void initState() {
    super.initState();
    // Skip permissions on web (not supported)
    if (kIsWeb) {
      // Auto-skip on web
      Future.delayed(const Duration(milliseconds: 100), () {
        _skipPermissions();
      });
    } else {
      _checkPermissions();
    }
  }

  Future<void> _skipPermissions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('permissions_asked', true);
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/home');
      }
    } catch (e) {
      print('Skip permissions error: $e');
      // Force navigation anyway
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/home');
      }
    }
  }

  Future<void> _checkPermissions() async {
    try {
      final location = await Permission.location.status;
      final bluetoothScan = await Permission.bluetoothScan.status;
      final bluetoothConnect = await Permission.bluetoothConnect.status;
      final notification = await Permission.notification.status;
      
      setState(() {
        _permissionStatuses['location'] = location;
        _permissionStatuses['bluetooth'] = 
            (bluetoothScan.isGranted && bluetoothConnect.isGranted) 
                ? PermissionStatus.granted 
                : PermissionStatus.denied;
        _permissionStatuses['notification'] = notification;
      });
    } catch (e) {
      print('Check permissions error: $e');
      // On error (like web), just mark as denied
      setState(() {
        _permissionStatuses['location'] = PermissionStatus.denied;
        _permissionStatuses['bluetooth'] = PermissionStatus.denied;
        _permissionStatuses['notification'] = PermissionStatus.denied;
      });
    }
  }

  Future<void> _requestAllPermissions() async {
    setState(() => _isRequesting = true);
    
    // Request Location
    await Permission.location.request();
    
    // Request Bluetooth
    await Permission.bluetoothScan.request();
    await Permission.bluetoothConnect.request();
    
    // Request Notification
    await Permission.notification.request();
    
    await _checkPermissions();
    setState(() => _isRequesting = false);
    
    // Mark as asked
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('permissions_asked', true);
    
    // Navigate to home
    if (mounted) {
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  bool _allPermissionsGranted() {
    return _permissionStatuses.values.every(
      (status) => status.isGranted || status.isLimited,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 40),
              // Icon
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF5B9BD5).withOpacity(0.2),
                ),
                child: const Icon(
                  Icons.security,
                  size: 60,
                  color: Color(0xFF5B9BD5),
                ),
              ),
              
              const SizedBox(height: 32),
              
              // Title
              const Text(
                'PERMISSIONS REQUIRED',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: 16),
              
              // Description
              Text(
                kIsWeb 
                    ? 'Bluetooth and GPS are limited on web. Please download the Android APK!'
                    : 'PulseTrack needs the following permissions to work properly:',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade400,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: 40),
              
              if (kIsWeb) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange, width: 1),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.orange),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Web uses limited data. For full testing use the Android APK.',
                          style: const TextStyle(color: Colors.orange, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
              
              // Permission items
              _PermissionItem(
                icon: Icons.location_on,
                title: 'Location (GPS)',
                description: 'To measure running and walking distance',
                status: _permissionStatuses['location']!,
                color: Colors.green,
              ),
              
              const SizedBox(height: 20),
              
              _PermissionItem(
                icon: Icons.bluetooth,
                title: 'Bluetooth',
                description: 'To connect to your fitness bracelet',
                status: _permissionStatuses['bluetooth']!,
                color: Colors.blue,
              ),
              
              const SizedBox(height: 20),
              
              _PermissionItem(
                icon: Icons.notifications,
                title: 'Notifications',
                description: 'For important notifications',
                status: _permissionStatuses['notification']!,
                color: Colors.orange,
              ),
              
              const SizedBox(height: 24),
              
              // Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isRequesting ? null : _requestAllPermissions,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B9BD5),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isRequesting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'RUXSAT BERISH',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Skip button
              TextButton(
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('permissions_asked', true);
                  if (mounted) {
                    Navigator.of(context).pushReplacementNamed('/home');
                  }
                },
                child: Text(
                  'Keyinroq',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade500,
                  ),
                ),
              ),
              
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final PermissionStatus status;
  final Color color;

  const _PermissionItem({
    required this.icon,
    required this.title,
    required this.description,
    required this.status,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isGranted = status.isGranted || status.isLimited;
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isGranted 
              ? color.withOpacity(0.5) 
              : const Color(0xFF1A1A1A),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.2),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          
          const SizedBox(width: 16),
          
          // Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
          
          // Status
          if (isGranted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '✓',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

