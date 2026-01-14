import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/providers/health_data_provider.dart';
import '../../../core/services/territory_service.dart';
import '../../activity/presentation/workout_summary_screen.dart';

/// GPS Tracking with Real Map
class GpsMapScreen extends StatefulWidget {
  const GpsMapScreen({super.key});

  @override
  State<GpsMapScreen> createState() => _GpsMapScreenState();
}

class _GpsMapScreenState extends State<GpsMapScreen> {
  Color _territoryColor = const Color(0xFF9C27B0);
  String _colorName = 'Binafsha';
  final MapController _mapController = MapController();
  final TerritoryService _territoryService = TerritoryService();
  List<dynamic> _territories = [];
  bool _isLoadingTerritories = false;
  
  @override
  void initState() {
    super.initState();
    _loadTerritoryColor();
    _loadTerritories();

    // After first frame, try to get current GPS location and center the map
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = Provider.of<HealthDataProvider>(context, listen: false);
      final pos = await provider.getCurrentGpsLocation();
      if (pos != null && mounted) {
        final latLng = LatLng(pos.latitude, pos.longitude);
        _mapController.move(latLng, 16.0);
      }
    });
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

  Future<void> _loadTerritories() async {
    setState(() => _isLoadingTerritories = true);
    
    try {
      // Load territories in a reasonable area (e.g., Tashkent)
      final territories = await _territoryService.getTerritoriesInBounds(
        minLat: 41.2,
        maxLat: 41.4,
        minLng: 69.1,
        maxLng: 69.4,
      );
      
      if (mounted) {
        setState(() {
          _territories = territories;
          _isLoadingTerritories = false;
        });
      }
    } catch (e) {
      print('Error loading territories: $e');
      if (mounted) {
        setState(() => _isLoadingTerritories = false);
      }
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
        final route = gpsService.routePoints;

        // Convert route to LatLng
        final routeLatLngs = route.map((loc) => LatLng(loc.latitude, loc.longitude)).toList();
        
        // Current location for map center
        final currentLatLng = location != null 
            ? LatLng(location.latitude, location.longitude)
            : const LatLng(41.2995, 69.2401); // Tashkent default

        return Scaffold(
          backgroundColor: const Color(0xFF0B0F14),
          body: Stack(
            children: [
              // Map
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: currentLatLng,
                  initialZoom: 16.0,
                  minZoom: 5.0,
                  maxZoom: 19.0,
                  keepAlive: true,
                ),
                children: [
                  // OpenStreetMap tiles
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.pulsetrack.app',
                    maxZoom: 19,
                  ),
                  
                  // Territory cells
                  if (_territories.isNotEmpty)
                    PolygonLayer(
                      polygons: _territories.map((territory) {
                        final lat = (territory['lat'] as num).toDouble();
                        final lng = (territory['lng'] as num).toDouble();
                        final cellSize = 0.001; // Approximately 100m
                        final colorValue = territory['color'] is String 
                            ? int.parse(territory['color']) 
                            : (territory['color'] as num).toInt();
                        final color = Color(colorValue);
                        
                        return Polygon(
                          points: [
                            LatLng(lat, lng),
                            LatLng(lat + cellSize, lng),
                            LatLng(lat + cellSize, lng + cellSize),
                            LatLng(lat, lng + cellSize),
                          ],
                          color: color.withOpacity(0.3),
                          borderColor: color,
                          borderStrokeWidth: 1.5,
                        );
                      }).toList(),
                    ),
                  
                  // Route polyline
                  if (routeLatLngs.isNotEmpty)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: routeLatLngs,
                          strokeWidth: 6.0,
                          color: _territoryColor,
                          borderStrokeWidth: 2.0,
                          borderColor: Colors.white.withOpacity(0.5),
                        ),
                      ],
                    ),
                  
                  // Start marker
                  if (routeLatLngs.isNotEmpty)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: routeLatLngs.first,
                          width: 40,
                          height: 40,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.flag,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  
                  // Current location marker
                  if (location != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: currentLatLng,
                          width: 50,
                          height: 50,
                          child: Container(
                            decoration: BoxDecoration(
                              color: _territoryColor,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 4),
                              boxShadow: [
                                BoxShadow(
                                  color: _territoryColor.withOpacity(0.5),
                                  blurRadius: 20,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.navigation,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              
              // Top Stats Overlay
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.7),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          // Header
                          Row(
                            children: [
                              IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(Icons.arrow_back),
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black.withOpacity(0.5),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 12,
                                      height: 12,
                                      decoration: BoxDecoration(
                                        color: _territoryColor,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _colorName,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          
                          const SizedBox(height: 16),
                          
                          // Stats Row
                          Row(
                            children: [
                              Expanded(
                                child: _StatBox(
                                  label: 'MASOFA',
                                  value: gpsService.formatDistance(distance),
                                  icon: Icons.straighten,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _StatBox(
                                  label: 'TEZLIK',
                                  value: gpsService.formatSpeed(speed),
                                  icon: Icons.speed,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _StatBox(
                                  label: 'VAQT',
                                  value: _formatDuration(gpsService.trackingDuration),
                                  icon: Icons.timer,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              
              // Bottom Controls
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withOpacity(0.8),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Recenter button
                          if (location != null)
                            Align(
                              alignment: Alignment.centerRight,
                              child: FloatingActionButton(
                                heroTag: 'recenter',
                                mini: true,
                                onPressed: () {
                                  _mapController.move(currentLatLng, 16.0);
                                },
                                backgroundColor: Colors.white,
                                child: Icon(Icons.my_location, color: _territoryColor),
                              ),
                            ),
                          
                          const SizedBox(height: 16),
                          
                          // Start/Stop Button
                          if (!isTracking) ...[
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  healthData.startGpsTracking();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.play_arrow),
                                label: const Text(
                                  'BOSHLASH',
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
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton.icon(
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
                                          calories: 0, // TODO: Calculate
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
                                icon: const Icon(Icons.stop),
                                label: const Text(
                                  'YAKUNLASH',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);
    
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatBox({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: Colors.grey.shade400,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

