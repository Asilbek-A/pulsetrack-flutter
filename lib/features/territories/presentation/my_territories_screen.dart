import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/services/territory_service.dart';

class MyTerritoriesScreen extends StatefulWidget {
  const MyTerritoriesScreen({super.key});

  @override
  State<MyTerritoriesScreen> createState() => _MyTerritoriesScreenState();
}

class _MyTerritoriesScreenState extends State<MyTerritoriesScreen> {
  final TerritoryService _territoryService = TerritoryService();
  final MapController _mapController = MapController();
  
  List<dynamic> _territories = [];
  Map<String, dynamic>? _stats;
  bool _isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _loadMyTerritories();
  }

  Future<void> _loadMyTerritories() async {
    setState(() => _isLoading = true);
    
    try {
      final result = await _territoryService.getMyTerritories();
      
      if (mounted) {
        setState(() {
          _territories = result['territories'] ?? [];
          _stats = result['stats'];
          _isLoading = false;
        });
        
        // Center map on territories
        if (_territories.isNotEmpty) {
          final firstTerritory = _territories.first;
          final lat = (firstTerritory['lat'] as num).toDouble();
          final lng = (firstTerritory['lng'] as num).toDouble();
          _mapController.move(LatLng(lat, lng), 14.0);
        }
      }
    } catch (e) {
      print('Error loading my territories: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: const Color(0xFF10141A),
        title: const Text('MENING TERRITORIYALARIM'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _territories.isEmpty
              ? _buildEmptyState()
              : Column(
                  children: [
                    // Stats Header
                    _buildStatsHeader(),
                    
                    // Map
                    Expanded(
                      child: _buildMap(),
                    ),
                  ],
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.map_outlined,
              size: 100,
              color: Colors.grey.shade700,
            ),
            const SizedBox(height: 24),
            Text(
              'Hali territoriyangiz yo\'q',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Yuguring va o\'z territoriyangizni yarating!',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E0FF),
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
              icon: const Icon(Icons.directions_run),
              label: const Text('YUGURISH BOSHLASH'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsHeader() {
    final totalCells = _stats?['totalCells'] ?? 0;
    final totalDistance = ((_stats?['totalDistance'] as num?)?.toDouble() ?? 0) / 1000;
    final totalTime = _stats?['totalTime'] ?? 0;
    final hours = totalTime ~/ 3600;
    final minutes = (totalTime % 3600) ~/ 60;
    
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF00E0FF).withOpacity(0.2),
            const Color(0xFF9C27B0).withOpacity(0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF00E0FF), width: 2),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.emoji_events,
                color: Color(0xFF00E0FF),
                size: 32,
              ),
              const SizedBox(width: 12),
              const Text(
                'SIZNING STATISTIKANGIZ',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  icon: Icons.map,
                  label: 'Territoriyalar',
                  value: totalCells.toString(),
                  color: const Color(0xFF00E0FF),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatBox(
                  icon: Icons.straighten,
                  label: 'Total distance',
                  value: '${totalDistance.toStringAsFixed(1)} km',
                  color: Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  icon: Icons.timer,
                  label: 'Jami vaqt',
                  value: hours > 0 ? '${hours}h ${minutes}m' : '${minutes}m',
                  color: Colors.purple,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatBox(
                  icon: Icons.terrain,
                  label: 'Hudud',
                  value: '${(totalCells * 0.01).toStringAsFixed(2)} km²',
                  color: Colors.green,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMap() {
    // Calculate center and bounds
    LatLng center = const LatLng(41.2995, 69.2401); // Tashkent default
    
    if (_territories.isNotEmpty) {
      double sumLat = 0, sumLng = 0;
      for (var territory in _territories) {
        sumLat += (territory['lat'] as num).toDouble();
        sumLng += (territory['lng'] as num).toDouble();
      }
      center = LatLng(sumLat / _territories.length, sumLng / _territories.length);
    }
    
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: center,
        initialZoom: 14.0,
        minZoom: 10.0,
        maxZoom: 18.0,
      ),
      children: [
        // OpenStreetMap tiles
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.pulsetrack.app',
          maxZoom: 19,
        ),
        
        // Territory cells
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
              color: color.withOpacity(0.5),
              borderColor: color,
              borderStrokeWidth: 2.0,
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatBox({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

