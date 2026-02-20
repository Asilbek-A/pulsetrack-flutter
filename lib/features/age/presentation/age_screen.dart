import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/health_data_provider.dart';
import '../../../core/models/age_models.dart';

class AgeScreen extends StatefulWidget {
  const AgeScreen({super.key});

  @override
  State<AgeScreen> createState() => _AgeScreenState();
}

class _AgeScreenState extends State<AgeScreen>
    with SingleTickerProviderStateMixin {
  BiologicalAge? _biologicalAge;
  bool _isCalculating = false;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _scaleAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );
    _calculateAge();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _calculateAge() async {
    final provider = Provider.of<HealthDataProvider>(context, listen: false);

    // Agar yetarli ma'lumot bo'lmasa, hisoblashga urinmaymiz
    if (!provider.hasEnoughDataForAge) {
      setState(() => _isCalculating = false);
      return;
    }

    setState(() => _isCalculating = true);
    await provider.calculateBiologicalAge();
    setState(() {
      _biologicalAge = provider.biologicalAge;
      _isCalculating = false;
    });
    if (_biologicalAge != null) {
      _animController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'AGE',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      body: _isCalculating
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Color(0xFF00D47E)),
                  SizedBox(height: 20),
                  Text(
                    'Biological Age hisoblanmoqda...',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ],
              ),
            )
          : _biologicalAge == null
              ? Consumer<HealthDataProvider>(
                  builder: (context, provider, _) =>
                      _buildLocked(provider),
                )
              : FadeTransition(
                  opacity: _fadeAnim,
                  child: ScaleTransition(
                    scale: _scaleAnim,
                    child: _buildContent(_biologicalAge!),
                  ),
                ),
    );
  }

  Widget _buildLocked(HealthDataProvider provider) {
    final days = provider.ageDataDaysCollected;
    final required = HealthDataProvider.minDaysForAge;
    final progress = days / required;

    // Steps to unlock Biological Age
    final steps = [
      _AgeUnlockStep(
        icon: Icons.watch_outlined,
        title: 'Connect your device',
        subtitle: 'Connect a smartwatch or sensor to start collecting HR data',
        done: provider.isConnected,
      ),
      _AgeUnlockStep(
        icon: Icons.bedtime_outlined,
        title: 'Days 1–7: Initial data',
        subtitle: 'HR, HRV and sleep data starts collecting',
        done: days >= 7,
      ),
      _AgeUnlockStep(
        icon: Icons.trending_up_outlined,
        title: 'Days 8–21: Building baseline',
        subtitle: 'Your personal HRV baseline is established',
        done: days >= 21,
      ),
      _AgeUnlockStep(
        icon: Icons.check_circle_outline,
        title: 'Day 33: Biological Age unlocks!',
        subtitle: 'Like WHOOP — precise calculation from 33 days of data',
        done: days >= 33,
      ),
    ];

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 16),

            // Lock icon with glow
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF161B22),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00D47E).withOpacity(0.15),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                size: 44,
                color: Color(0xFF00D47E),
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'BIOLOGIK YOSH',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 2.5,
                color: Colors.grey,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Ma\'lumotlar yig\'ilmoqda',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'WHOOP kabi, biologik yoshni aniq hisoblash uchun\n$required kunlik real sensor ma\'lumoti kerak.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade500,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),

            // Progress bar
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF161B22),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Tayyorlik',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade400),
                      ),
                      Text(
                        '$days / $required kun',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF00D47E),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: Colors.white.withOpacity(0.08),
                      valueColor: const AlwaysStoppedAnimation(Color(0xFF00D47E)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${(progress * 100).toInt()}% to\'ldirildi',
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Steps list
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF161B22),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: steps.asMap().entries.map((e) {
                  final idx = e.key;
                  final step = e.value;
                  final isLast = idx == steps.length - 1;
                  return _UnlockStepRow(step: step, isLast: isLast);
                }).toList(),
              ),
            ),

            const SizedBox(height: 24),

            // Tip
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF00D47E).withOpacity(0.07),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: const Color(0xFF00D47E).withOpacity(0.2), width: 1),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      color: Color(0xFF00D47E), size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Keep wearing your device — HR, HRV and sleep data will be collected automatically.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade400,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BiologicalAge age) {
    return SingleChildScrollView(
      child: Column(
        children: [
          _HeroAgeSection(age: age),
          const SizedBox(height: 8),
          _ScaleBar(age: age),
          const SizedBox(height: 24),
          _FactorsSection(age: age),
          const SizedBox(height: 24),
          _WhatThisMeansSection(age: age),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// HERO — katta raqam va hol
// ─────────────────────────────────────────────────────────────────
class _HeroAgeSection extends StatelessWidget {
  final BiologicalAge age;
  const _HeroAgeSection({required this.age});

  @override
  Widget build(BuildContext context) {
    final diff = age.ageDifference;
    final isYounger = diff < 0;
    final color = diff == 0
        ? Colors.amber
        : isYounger
            ? const Color(0xFF00D47E)
            : const Color(0xFFFF4B5C);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          // Label
          Text(
            'BIOLOGIK YOSH',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 2.5,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 24),

          // Arc gauge + number
          _ArcGauge(age: age, color: color),

          const SizedBox(height: 28),

          // Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: color.withOpacity(0.4), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  diff == 0
                      ? Icons.remove
                      : isYounger
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_upward_rounded,
                  color: color,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  diff == 0
                      ? 'Ageingizga mos'
                      : '${diff.abs()} yosh ${isYounger ? "yoshroq" : "kattaroq"}',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Chronological
          RichText(
            text: TextSpan(
              style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
              children: [
                const TextSpan(text: 'Haqiqiy yosh: '),
                TextSpan(
                  text: '${age.chronologicalAge}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const TextSpan(text: '  •  Biologik: '),
                TextSpan(
                  text: '${age.biologicalAge}',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w600,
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

// ─────────────────────────────────────────────────────────────────
// ARC GAUGE
// ─────────────────────────────────────────────────────────────────
class _ArcGauge extends StatelessWidget {
  final BiologicalAge age;
  final Color color;
  const _ArcGauge({required this.age, required this.color});

  @override
  Widget build(BuildContext context) {
    final score = age.ageScore / 100.0;
    return SizedBox(
      width: 200,
      height: 200,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(200, 200),
            painter: _ArcPainter(progress: score, color: color),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${age.biologicalAge}',
                style: const TextStyle(
                  fontSize: 72,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  height: 1.0,
                ),
              ),
              Text(
                'YOSH',
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 2,
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final double progress;
  final Color color;
  const _ArcPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;
    const startAngle = math.pi * 0.75;
    const sweepMax = math.pi * 1.5;

    // Background arc
    final bgPaint = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepMax,
      false,
      bgPaint,
    );

    // Progress arc
    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepMax * progress,
      false,
      fgPaint,
    );

    // Glow dot at end
    final angle = startAngle + sweepMax * progress;
    final dotX = center.dx + radius * math.cos(angle);
    final dotY = center.dy + radius * math.sin(angle);
    final glowPaint = Paint()
      ..color = color.withOpacity(0.5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(Offset(dotX, dotY), 8, glowPaint);
    final dotPaint = Paint()..color = color;
    canvas.drawCircle(Offset(dotX, dotY), 5, dotPaint);
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.progress != progress || old.color != color;
}

// ─────────────────────────────────────────────────────────────────
// SCALE BAR — 20 dan 80 gacha chiziq
// ─────────────────────────────────────────────────────────────────
class _ScaleBar extends StatelessWidget {
  final BiologicalAge age;
  const _ScaleBar({required this.age});

  @override
  Widget build(BuildContext context) {
    const minAge = 18.0;
    const maxAge = 80.0;
    final bioPos = ((age.biologicalAge - minAge) / (maxAge - minAge)).clamp(0.0, 1.0);
    final chroPos = ((age.chronologicalAge - minAge) / (maxAge - minAge)).clamp(0.0, 1.0);
    final isYounger = age.ageDifference < 0;
    final color = age.ageDifference == 0
        ? Colors.amber
        : isYounger
            ? const Color(0xFF00D47E)
            : const Color(0xFFFF4B5C);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'YOŞ SHKALASI',
              style: TextStyle(
                fontSize: 10,
                letterSpacing: 2,
                color: Colors.grey.shade500,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            LayoutBuilder(builder: (context, constraints) {
              final w = constraints.maxWidth;
              return Column(
                children: [
                  SizedBox(
                    height: 40,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Track
                        Positioned(
                          top: 18,
                          left: 0,
                          right: 0,
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        // Filled portion between min and bio
                        Positioned(
                          top: 18,
                          left: 0,
                          width: w * bioPos,
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.4),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        // Chronological marker
                        Positioned(
                          top: 6,
                          left: (w * chroPos - 1).clamp(0.0, w - 2),
                          child: Column(
                            children: [
                              Container(
                                width: 2,
                                height: 12,
                                color: Colors.white.withOpacity(0.4),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                width: 2,
                                height: 12,
                                color: Colors.white.withOpacity(0.4),
                              ),
                            ],
                          ),
                        ),
                        // Biological age dot
                        Positioned(
                          top: 10,
                          left: (w * bioPos - 10).clamp(0.0, w - 20),
                          child: Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: color.withOpacity(0.5),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${minAge.toInt()}',
                          style: TextStyle(
                              fontSize: 10, color: Colors.grey.shade600)),
                      Text('${maxAge.toInt()}',
                          style: TextStyle(
                              fontSize: 10, color: Colors.grey.shade600)),
                    ],
                  ),
                ],
              );
            }),
            const SizedBox(height: 12),
            Row(
              children: [
                _ScaleLegend(
                    color: color,
                    label: 'Biologik: ${age.biologicalAge}'),
                const SizedBox(width: 20),
                _ScaleLegend(
                    color: Colors.white.withOpacity(0.4),
                    label: 'Haqiqiy: ${age.chronologicalAge}',
                    isDash: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScaleLegend extends StatelessWidget {
  final Color color;
  final String label;
  final bool isDash;
  const _ScaleLegend(
      {required this.color, required this.label, this.isDash = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        isDash
            ? Row(
                children: [
                  Container(width: 6, height: 2, color: color),
                  const SizedBox(width: 2),
                  Container(width: 6, height: 2, color: color),
                ],
              )
            : Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
        const SizedBox(width: 6),
        Text(label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// FACTORS SECTION
// ─────────────────────────────────────────────────────────────────
class _FactorsSection extends StatelessWidget {
  final BiologicalAge age;
  const _FactorsSection({required this.age});

  static const _factorMeta = <String, Map<String, dynamic>>{
    'HRV':              {'label': 'HRV — Heart Rate Variability (33-day avg)', 'icon': Icons.favorite_border},
    'RestingHR':        {'label': 'Resting Heart Rate (33-day avg)', 'icon': Icons.monitor_heart_outlined},
    'Recovery':         {'label': 'Tiklanish skori (33-kun avg)', 'icon': Icons.battery_charging_full},
    'SleepDuration':    {'label': 'Sleep Duration (33-day avg)', 'icon': Icons.bedtime_outlined},
    'SleepQuality':     {'label': 'Sleep Quality / efficiency (33-kun)', 'icon': Icons.nights_stay_outlined},
    'RestorativeSleep': {'label': 'Deep + REM Sleep (33-kun avg)', 'icon': Icons.self_improvement},
    'DailySteps':       {'label': 'Daily Steps (33-day avg)', 'icon': Icons.directions_walk},
    'ActiveMinutes':    {'label': 'Faol daqiqalar (33-kun avg)', 'icon': Icons.directions_run},
    'CardioZone1_3':    {'label': 'Kardio zona 1-3 (33-kun avg)', 'icon': Icons.speed},
    'IntenseZone4_5':   {'label': 'Intensiv zona 4-5 (33-kun avg)', 'icon': Icons.local_fire_department},
    'Strain':           {'label': 'Strain skori (33-kun avg)', 'icon': Icons.fitness_center},
    'BMI':              {'label': 'BMI — Tana massasi indeksi', 'icon': Icons.accessibility_new},
    'VO2Max':           {'label': 'VO₂ Max — Aerob quvvat', 'icon': Icons.air},
    'LeanMass':         {'label': 'Yog\'siz tana massasi %', 'icon': Icons.person_outline},
    'SpO2':             {'label': 'Qon kislorodi SpO₂ (33-kun avg)', 'icon': Icons.water_drop_outlined},
    'RespiratoryRate':  {'label': 'Respiratory Rate (33-day avg)', 'icon': Icons.wind_power},
    'Stress':           {'label': 'Stress darajasi (33-kun avg)', 'icon': Icons.psychology_outlined},
  };

  @override
  Widget build(BuildContext context) {
    if (age.factors.isEmpty) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FAKTORLAR',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 2,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF161B22),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: age.factors.entries.toList().asMap().entries.map((e) {
                final idx = e.key;
                final entry = e.value;
                final isLast = idx == age.factors.length - 1;
                return _FactorRow(
                  key: ValueKey(entry.key),
                  factorKey: entry.key,
                  impact: entry.value,
                  isLast: isLast,
                  meta: _factorMeta[entry.key] ?? {'label': entry.key, 'icon': Icons.circle_outlined},
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _FactorRow extends StatelessWidget {
  final String factorKey;
  final double impact;
  final bool isLast;
  final Map<String, dynamic> meta;

  const _FactorRow({
    super.key,
    required this.factorKey,
    required this.impact,
    required this.isLast,
    required this.meta,
  });

  @override
  Widget build(BuildContext context) {
    final isGood = impact < 0;
    final color = impact == 0
        ? Colors.amber
        : isGood
            ? const Color(0xFF00D47E)
            : const Color(0xFFFF4B5C);
    final barWidth = (impact.abs() / 2.0).clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(
                  color: Colors.white.withOpacity(0.06),
                  width: 1,
                ),
              ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          // Icon
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(meta['icon'] as IconData, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          // Label + bar
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meta['label'] as String,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                LayoutBuilder(builder: (ctx, constraints) {
                  return Stack(
                    children: [
                      Container(
                        height: 4,
                        width: constraints.maxWidth,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.07),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Container(
                        height: 4,
                        width: constraints.maxWidth * barWidth,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Impact badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              impact == 0
                  ? '—'
                  : '${isGood ? "-" : "+"}${impact.abs().toStringAsFixed(1)}y',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// UNLOCK STEP MODELS & ROW
// ─────────────────────────────────────────────────────────────────
class _AgeUnlockStep {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool done;
  const _AgeUnlockStep({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.done,
  });
}

class _UnlockStepRow extends StatelessWidget {
  final _AgeUnlockStep step;
  final bool isLast;
  const _UnlockStepRow({required this.step, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final color = step.done ? const Color(0xFF00D47E) : Colors.grey.shade700;
    return Container(
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(
                    color: Colors.white.withOpacity(0.06), width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              step.done ? Icons.check_rounded : step.icon,
              color: color,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: step.done ? Colors.white : Colors.grey.shade400,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  step.subtitle,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          if (step.done)
            const Icon(Icons.check_circle_rounded,
                color: Color(0xFF00D47E), size: 18),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// WHAT THIS MEANS SECTION
// ─────────────────────────────────────────────────────────────────
class _WhatThisMeansSection extends StatelessWidget {
  final BiologicalAge age;
  const _WhatThisMeansSection({required this.age});

  @override
  Widget build(BuildContext context) {
    final diff = age.ageDifference;
    final isYounger = diff < 0;

    String title;
    String description;
    IconData icon;
    Color color;

    if (diff <= -3) {
      title = 'Excellent result! 🏆';
      description =
          'Your biological age is significantly younger than your chronological age. A healthy lifestyle, great sleep, and an active routine are the key factors.';
      icon = Icons.emoji_events_outlined;
      color = const Color(0xFF00D47E);
    } else if (diff < 0) {
      title = 'Good result';
      description =
          'Your biological age is slightly below your chronological age. Keep going — small improvements make a big difference.';
      icon = Icons.thumb_up_outlined;
      color = const Color(0xFF00D47E);
    } else if (diff == 0) {
      title = 'On track';
      description =
          'Your health matches your age. Regular exercise and quality sleep will help you get ahead.';
      icon = Icons.balance_outlined;
      color = Colors.amber;
    } else if (diff <= 3) {
      title = 'Room to improve';
      description =
          'Your biological age is slightly above average. Improving sleep quality, HRV, and daily activity can turn this around.';
      icon = Icons.trending_up_outlined;
      color = const Color(0xFFFF9800);
    } else {
      title = 'Action needed';
      description =
          'Your biological age is significantly above your chronological age. Focus more on sleep quality, regular exercise, and recovery.';
      icon = Icons.warning_amber_outlined;
      color = const Color(0xFFFF4B5C);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2), width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade400,
                      height: 1.5,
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
