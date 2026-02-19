import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/providers/health_data_provider.dart';
import '../../activity/presentation/workout_summary_screen.dart';

/// GPS Tracking Test Screen
class GpsTrackingScreen extends StatefulWidget {
  const GpsTrackingScreen({super.key});

  @override
  State<GpsTrackingScreen> createState() => _GpsTrackingScreenState();
}

class _GpsTrackingScreenState extends State<GpsTrackingScreen> {
  Color _territoryColor = const Color(0xFF9C27B0);
  String _colorName = 'Binafsha';

  @override
  void initState() {
    super.initState();
    _loadTerritoryColor();
  }

  Future<void> _loadTerritoryColor() async {
    final prefs = await SharedPreferences.getInstance();
    final colorValue = prefs.getInt('territoryColorValue') ?? 0xFF9C27B0;
    final colorName = prefs.getString('territoryColorName') ?? 'Binafsha';
    
    if (mounted) {
      setState(() {
        _territoryColor = Color(colorValue);
        _colorName = colorName;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HealthDataProvider>(
      builder: (context, healthData, child) {
        final isTracking = healthData.isGpsTracking;
        final location = healthData.currentLocation;
        final distance = healthData.gpsDistance;
        final speed = healthData.gpsSpeed;
        final gpsService = healthData.gpsService;

        return Scaffold(
          backgroundColor: const Color(0xFF000000),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: const Text('GPS TRACKING'),
            centerTitle: true,
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Territory Color Badge
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _territoryColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _territoryColor, width: 2),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: _territoryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Sizning rangingiz',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(
                                _colorName,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: _territoryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.map, color: Colors.grey),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Status
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isTracking 
                          ? Colors.green.withOpacity(0.2)
                          : Colors.grey.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isTracking ? Colors.green : Colors.grey,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          isTracking ? Icons.gps_fixed : Icons.gps_off,
                          size: 48,
                          color: isTracking ? Colors.green : Colors.grey,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isTracking ? 'TRACKING ACTIVE' : 'TRACKING STOPPED',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isTracking ? Colors.green : Colors.grey,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // Metrics
                  if (isTracking || distance > 0) ...[
                    _MetricCard(
                      icon: Icons.straighten,
                      label: 'DISTANCE',
                      value: gpsService.formatDistance(distance),
                      color: Colors.blue,
                    ),
                    const SizedBox(height: 16),
                    _MetricCard(
                      icon: Icons.speed,
                      label: 'SPEED',
                      value: gpsService.formatSpeed(speed),
                      color: Colors.orange,
                    ),
                    const SizedBox(height: 16),
                    _MetricCard(
                      icon: Icons.timer,
                      label: 'DURATION',
                      value: gpsService.formatDuration(gpsService.trackingDuration),
                      color: Colors.purple,
                    ),
                    const SizedBox(height: 16),
                    _MetricCard(
                      icon: Icons.trending_up,
                      label: 'AVERAGE SPEED',
                      value: gpsService.formatSpeed(gpsService.getAverageSpeed()),
                      color: Colors.teal,
                    ),
                    const SizedBox(height: 16),
                    _MetricCard(
                      icon: Icons.landscape,
                      label: 'ELEVATION GAIN',
                      value: '${gpsService.getElevationGain().toStringAsFixed(0)} m',
                      color: Colors.green,
                    ),
                  ],
                  
                  if (location != null) ...[
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10141A),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CURRENT LOCATION',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Lat: ${location.latitude.toStringAsFixed(6)}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          Text(
                            'Lon: ${location.longitude.toStringAsFixed(6)}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          Text(
                            'Alt: ${location.altitude.toStringAsFixed(1)} m',
                            style: const TextStyle(fontSize: 13),
                          ),
                          Text(
                            'Accuracy: ${location.accuracy.toStringAsFixed(1)} m',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                  
                  const Spacer(),
                  
                  // Buttons
                  if (!isTracking) ...[
                    SizedBox(
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () async {
                          final success = await healthData.startGpsTracking();
                          if (!success && mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('GPS permission kerak! Settings\'ga boring.'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'START TRACKING',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    SizedBox(
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () async {
                          await healthData.stopGpsTracking();
                          
                          // Navigate to summary
                          if (mounted) {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => WorkoutSummaryScreen(
                                  duration: gpsService.trackingDuration,
                                  distance: distance,
                                  avgSpeed: gpsService.getAverageSpeed(),
                                  avgHR: healthData.currentHR,
                                  calories: 0, // TODO: Calculate from HR
                                  strain: 0, // TODO: Calculate
                                  workoutType: 'Yugurish',
                                ),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'FINISH WORKOUT',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                  
                  if (!isTracking && distance > 0) ...[
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () {
                        healthData.resetGpsTracking();
                      },
                      child: const Text(
                        'RESET',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w300,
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

