import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/providers/health_data_provider.dart';
import '../../../core/services/territory_service.dart';
import '../../../core/api_client.dart';

enum PostPrivacy {
  publicAll,      // 🌍 Barcha foydalanuvchilarga
  community,      // 👥 Community'ga
  privateOnly,    // 🔒 Faqat o'zimda
}

class WorkoutSummaryScreen extends StatefulWidget {
  final Duration duration;
  final double distance;
  final double avgSpeed;
  final int avgHR;
  final double calories;
  final double strain;
  final String workoutType;

  const WorkoutSummaryScreen({
    super.key,
    required this.duration,
    required this.distance,
    required this.avgSpeed,
    required this.avgHR,
    required this.calories,
    required this.strain,
    this.workoutType = 'Yugurish',
  });

  @override
  State<WorkoutSummaryScreen> createState() => _WorkoutSummaryScreenState();
}

class _WorkoutSummaryScreenState extends State<WorkoutSummaryScreen> {
  PostPrivacy? _selectedPrivacy;
  bool _isSaving = false;
  final ApiClient _apiClient = ApiClient.instance;
  late final TextEditingController _captionController;

  @override
  void initState() {
    super.initState();
    final defaultCaption =
        '${_formatDistance(widget.distance)} yugurdim! 🔥';
    _captionController = TextEditingController(text: defaultCaption);
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Mashq yakunlandi!'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Success Icon
            Center(
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.green.withOpacity(0.2),
                ),
                child: const Icon(
                  Icons.check_circle,
                  size: 48,
                  color: Colors.green,
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Workout Type
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF00E0FF).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF00E0FF), width: 1),
                ),
                child: Text(
                  widget.workoutType.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF00E0FF),
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 32),

            // Caption editor
            const Text(
              'Post matni',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _captionController,
              maxLines: 2,
              maxLength: 120,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Masalan: Bugun zo‘r yugurish bo‘ldi! 💪',
                counterText: '',
                filled: true,
                fillColor: const Color(0xFF10141A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade800),
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Main Metrics
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF10141A),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _SummaryMetric(
                    icon: Icons.straighten,
                    label: 'MASOFA',
                    value: _formatDistance(widget.distance),
                    color: Colors.blue,
                  ),
                  const Divider(height: 32, color: Color(0xFF1A1A1A)),
                  _SummaryMetric(
                    icon: Icons.timer,
                    label: 'VAQT',
                    value: _formatDuration(widget.duration),
                    color: Colors.purple,
                  ),
                  const Divider(height: 32, color: Color(0xFF1A1A1A)),
                  _SummaryMetric(
                    icon: Icons.speed,
                    label: 'O\'RTACHA TEZLIK',
                    value: '${widget.avgSpeed.toStringAsFixed(1)} km/h',
                    color: Colors.orange,
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Secondary Metrics
            Row(
              children: [
                Expanded(
                  child: _SmallMetricCard(
                    icon: Icons.favorite,
                    label: 'O\'RTACHA HR',
                    value: '${widget.avgHR}',
                    unit: 'BPM',
                    color: Colors.red,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SmallMetricCard(
                    icon: Icons.local_fire_department,
                    label: 'CALORIYA',
                    value: '${widget.calories.round()}',
                    unit: 'KCAL',
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            Row(
              children: [
                Expanded(
                  child: _SmallMetricCard(
                    icon: Icons.flash_on,
                    label: 'STRAIN',
                    value: widget.strain.toStringAsFixed(1),
                    unit: '',
                    color: const Color(0xFF00E0FF),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SmallMetricCard(
                    icon: Icons.show_chart,
                    label: 'PACE',
                    value: _formatPace(widget.avgSpeed),
                    unit: '',
                    color: Colors.green,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 32),
            
            // Privacy Selection
            const Text(
              '📤 NATIJANI BO\'LISHISH?',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: 16),
            
            _PrivacyOption(
              icon: Icons.public,
              title: 'Barcha foydalanuvchilarga',
              subtitle: 'Global feed - hamma ko\'radi',
              color: Colors.green,
              isSelected: _selectedPrivacy == PostPrivacy.publicAll,
              onTap: () => setState(() => _selectedPrivacy = PostPrivacy.publicAll),
            ),
            
            const SizedBox(height: 12),
            
            _PrivacyOption(
              icon: Icons.groups,
              title: 'Community\'ga post qilish',
              subtitle: 'Faqat do\'stlaringiz',
              color: Colors.blue,
              isSelected: _selectedPrivacy == PostPrivacy.community,
              onTap: () => setState(() => _selectedPrivacy = PostPrivacy.community),
            ),
            
            const SizedBox(height: 12),
            
            _PrivacyOption(
              icon: Icons.lock,
              title: 'Faqat o\'zimda saqlash',
              subtitle: 'Hech kim ko\'rmaydi',
              color: Colors.grey,
              isSelected: _selectedPrivacy == PostPrivacy.privateOnly,
              onTap: () => setState(() => _selectedPrivacy = PostPrivacy.privateOnly),
            ),
            
            const SizedBox(height: 32),
            
            // Save Button
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: _selectedPrivacy != null && !_isSaving ? _saveWorkout : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00E0FF),
                  disabledBackgroundColor: Colors.grey.shade800,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'SAQLASH',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveWorkout() async {
    setState(() => _isSaving = true);
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final colorValue = prefs.getInt('territoryColorValue') ?? 0xFF9C27B0;
      final colorName = prefs.getString('territoryColorName') ?? 'Binafsha';
      
      final healthData = Provider.of<HealthDataProvider>(context, listen: false);
      final route = healthData.gpsService.routePoints;
      
      // Save territory route
      if (route.isNotEmpty) {
        final territoryService = TerritoryService();
        final result = await territoryService.saveWorkoutRoute(
          workoutType: widget.workoutType,
          distance: widget.distance,
          durationSeconds: widget.duration.inSeconds,
          avgSpeed: widget.avgSpeed,
          route: route,
          color: colorValue,
          colorName: colorName,
        );
        
        print('Territory saved: ${result['stats']}');
      }
      
      // Create post if not private
      if (_selectedPrivacy != PostPrivacy.privateOnly) {
        try {
          final privacyMap = {
            PostPrivacy.publicAll: 'public_all',
            PostPrivacy.community: 'community',
            PostPrivacy.privateOnly: 'private',
          };
          final caption = _captionController.text.trim().isEmpty
              ? '${_formatDistance(widget.distance)} yugurdim! 🔥'
              : _captionController.text.trim();

          // Prepare simple route for post (only lat/lng)
          final routeJson = route
              .map((p) => {
                    'lat': p.latitude,
                    'lng': p.longitude,
                  })
              .toList();

          await _apiClient.dio.post('/posts', data: {
            'type': 'workout',
            'privacy': privacyMap[_selectedPrivacy],
            'content': caption,
            'workoutType': widget.workoutType,
            'distance': widget.distance,
            'durationSeconds': widget.duration.inSeconds,
            'avgHeartRate': widget.avgHR,
            'maxHeartRate': widget.avgHR + 20, // Approximate
            'calories': widget.calories,
            'strain': widget.strain,
            'avgSpeed': widget.avgSpeed,
            'route': routeJson,
          });
        } catch (e) {
          print('Error creating post: $e');
        }
      }
      
      if (!mounted) return;
      
      String message;
      switch (_selectedPrivacy!) {
        case PostPrivacy.publicAll:
          message = 'Mashq saqlandi va barcha foydalanuvchilarga ko\'rsatildi! 🌍';
          break;
        case PostPrivacy.community:
          message = 'Mashq saqlandi va community\'ga post qilindi! 👥';
          break;
        case PostPrivacy.privateOnly:
          message = 'Mashq shaxsiy arxivga saqlandi! 🔒';
          break;
      }
      
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      
      setState(() => _isSaving = false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Xatolik yuz berdi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.toStringAsFixed(0)} m';
    }
    return '${(meters / 1000).toStringAsFixed(2)} km';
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

  String _formatPace(double kmh) {
    if (kmh == 0) return '--:--';
    final minPerKm = 60 / kmh;
    final minutes = minPerKm.floor();
    final seconds = ((minPerKm - minutes) * 60).round();
    return '$minutes:${seconds.toString().padLeft(2, '0')}/km';
  }
}

class _SummaryMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _SummaryMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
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
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade500,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SmallMetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final Color color;

  const _SmallMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 12),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey.shade500,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    unit,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PrivacyOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _PrivacyOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected 
              ? color.withOpacity(0.15)
              : const Color(0xFF10141A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : const Color(0xFF1A1A1A),
            width: isSelected ? 2 : 1,
          ),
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
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? color : Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: color,
                size: 24,
              ),
          ],
        ),
      ),
    );
  }
}

