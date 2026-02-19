import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/providers/health_data_provider.dart';
import '../../gps/presentation/gps_map_screen.dart';
import 'color_selection_screen.dart';

/// Main Activity Screen - Workout selection and history
class ActivityMainScreen extends StatefulWidget {
  const ActivityMainScreen({super.key});

  @override
  State<ActivityMainScreen> createState() => _ActivityMainScreenState();
}

class _ActivityMainScreenState extends State<ActivityMainScreen> {
  bool _isCheckingColor = true;
  String _selectedColorName = '';
  Color _selectedColor = const Color(0xFF9C27B0);

  @override
  void initState() {
    super.initState();
    _checkColorSelection();
  }

  Future<void> _checkColorSelection() async {
    final prefs = await SharedPreferences.getInstance();
    final hasSelected = prefs.getBool('hasSelectedTerritoryColor') ?? false;
    
    if (!hasSelected && mounted) {
      // Show color selection screen
      final result = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => const ColorSelectionScreen(),
          fullscreenDialog: true,
        ),
      );
      
      if (result == true && mounted) {
        await _loadColorData();
      }
    } else {
      await _loadColorData();
    }
    
    if (mounted) {
      setState(() => _isCheckingColor = false);
    }
  }

  Future<void> _loadColorData() async {
    final prefs = await SharedPreferences.getInstance();
    final colorName = prefs.getString('territoryColorName') ?? 'Binafsha';
    final colorValue = prefs.getInt('territoryColorValue') ?? 0xFF9C27B0;
    
    setState(() {
      _selectedColorName = colorName;
      _selectedColor = Color(colorValue);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingColor) {
      return const Scaffold(
        backgroundColor: Color(0xFF000000),
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    
    return _buildMainContent(context);
  }

  Widget _buildMainContent(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'ACTIVITY',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 1.5),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Card with Territory Color
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _selectedColor,
                    _selectedColor.withOpacity(0.7),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Yangi mashq boshlang',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Sizning rangingiz: $_selectedColorName',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: Center(
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: _selectedColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      '🗺️ Yugurgan hududlaringiz xaritada shu rangda ko\'rinadi',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Quick Stats
            Consumer<HealthDataProvider>(
              builder: (context, healthData, _) {
                return Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.local_fire_department,
                        label: 'Bugungi strain',
                        value: healthData.strainScore.toStringAsFixed(1),
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.show_chart,
                        label: 'Bugungi qadam',
                        value: healthData.todaySteps.toString(),
                        color: Colors.blue,
                      ),
                    ),
                  ],
                );
              },
            ),
            
            const SizedBox(height: 24),
            
            // Change Color Button
            OutlinedButton.icon(
              onPressed: () async {
                final result = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => const ColorSelectionScreen(),
                    fullscreenDialog: true,
                  ),
                );
                
                if (result == true) {
                  await _loadColorData();
                }
              },
              icon: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: _selectedColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
              label: Text('Rang o\'zgartirish: $_selectedColorName'),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: _selectedColor),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
            
            const SizedBox(height: 24),
            
            const Text(
              'MASHQ TURINI TANLANG',
              style: TextStyle(
                fontSize: 12,
                letterSpacing: 1.2,
                color: Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Workout Types
            _WorkoutTypeCard(
              icon: Icons.directions_run,
              title: 'Yugurish (Outdoor)',
              subtitle: 'GPS xarita + real-time tracking',
              color: const Color(0xFF00E0FF),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const GpsMapScreen(),
                  ),
                );
              },
            ),
            
            const SizedBox(height: 12),
            
            _WorkoutTypeCard(
              icon: Icons.directions_bike,
              title: 'Velosiped',
              subtitle: 'Velosipedda sayr',
              color: const Color(0xFF10B981),
              onTap: () {
                // TODO: Implement cycling workout
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Coming soon!')),
                );
              },
            ),
            
            const SizedBox(height: 12),
            
            _WorkoutTypeCard(
              icon: Icons.fitness_center,
              title: 'Zal mashqi',
              subtitle: 'Kuch mashqlari',
              color: const Color(0xFFF59E0B),
              onTap: () {
                // TODO: Implement gym workout
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Coming soon!')),
                );
              },
            ),
            
            const SizedBox(height: 12),
            
            _WorkoutTypeCard(
              icon: Icons.flash_on,
              title: 'HIIT',
              subtitle: 'Yuqori intensiv mashq',
              color: const Color(0xFFEF4444),
              onTap: () {
                // TODO: Implement HIIT workout
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Coming soon!')),
                );
              },
            ),
            
            const SizedBox(height: 12),
            
            _WorkoutTypeCard(
              icon: Icons.self_improvement,
              title: 'Yoga',
              subtitle: 'Cho\'zilish va meditatsiya',
              color: const Color(0xFF6366F1),
              onTap: () {
                // TODO: Implement yoga workout
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Coming soon!')),
                );
              },
            ),
            
            const SizedBox(height: 12),
            
            _WorkoutTypeCard(
              icon: Icons.directions_walk,
              title: 'Yurish',
              subtitle: 'GPS xarita + tracking',
              color: const Color(0xFF00D47E),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const GpsMapScreen(),
                  ),
                );
              },
            ),
            
            const SizedBox(height: 24),
            
            // Recent Workouts (placeholder)
            const Text(
              'SO\'NGGI MASHQLAR',
              style: TextStyle(
                fontSize: 12,
                letterSpacing: 1.2,
                color: Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: 16),
            
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: const Color(0xFF10141A),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Icon(Icons.fitness_center, size: 48, color: Colors.grey.shade700),
                  const SizedBox(height: 16),
                  Text(
                    'Hali mashq yo\'q',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Birinchi mashqingizni boshlang!',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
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
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1A1F2A), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.15),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w300,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey.shade500,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkoutTypeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _WorkoutTypeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF10141A),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1A1F2A), width: 0.5),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withOpacity(0.15),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: Colors.grey.shade700,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

