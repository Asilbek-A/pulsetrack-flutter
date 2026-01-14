import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/health_data_provider.dart';
import '../../../core/models/age_models.dart';

class AgeScreen extends StatefulWidget {
  const AgeScreen({super.key});

  @override
  State<AgeScreen> createState() => _AgeScreenState();
}

class _AgeScreenState extends State<AgeScreen> {
  BiologicalAge? _biologicalAge;
  bool _isCalculating = false;

  @override
  void initState() {
    super.initState();
    _calculateAge();
  }

  Future<void> _calculateAge() async {
    setState(() => _isCalculating = true);

    final provider = Provider.of<HealthDataProvider>(context, listen: false);
    
    // Calculate age using provider method
    await provider.calculateBiologicalAge();
    
    setState(() {
      _biologicalAge = provider.biologicalAge;
      _isCalculating = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F14),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'AGE',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 1.5),
        ),
        centerTitle: true,
      ),
      body: _isCalculating
          ? const Center(child: CircularProgressIndicator())
          : _biologicalAge == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.info_outline, size: 64, color: Colors.grey.shade600),
                      const SizedBox(height: 16),
                      Text(
                        'Ma\'lumotlar yetarli emas',
                        style: TextStyle(color: Colors.grey.shade400, fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Yosh hisoblash uchun kamida 7 kunlik ma\'lumotlar kerak',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _AgeDisplayCard(age: _biologicalAge!),
                      const SizedBox(height: 24),
                      _AgeFactorsCard(age: _biologicalAge!),
                      const SizedBox(height: 24),
                      _AgeComparisonCard(age: _biologicalAge!),
                    ],
                  ),
                ),
    );
  }
}

class _AgeDisplayCard extends StatelessWidget {
  final BiologicalAge age;

  const _AgeDisplayCard({required this.age});

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;
    final isYounger = age.ageDifference < 0;
    final color = isYounger ? const Color(0xFF00D47E) : const Color(0xFFFF4B5C);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Text(
            'BIOLOGICAL AGE',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 2,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${age.biologicalAge}',
                style: const TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 12, left: 4),
                child: Text(
                  'yosh',
                  style: TextStyle(
                    fontSize: 20,
                    color: Colors.grey,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isYounger ? Icons.trending_down : Icons.trending_up,
                  color: color,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  '${age.ageDifference.abs()} yosh ${isYounger ? 'yoshroq' : 'kattaroq'}',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Chronological: ${age.chronologicalAge} yosh',
            style: TextStyle(
              color: Colors.grey.shade400,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _AgeFactorsCard extends StatelessWidget {
  final BiologicalAge age;

  const _AgeFactorsCard({required this.age});

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'FACTORS',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 2,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 16),
          ...age.factors.entries.map((entry) {
            final impact = entry.value;
            final isPositive = impact < 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.key,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: (isPositive ? Colors.green : Colors.red).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${isPositive ? '-' : '+'}${impact.abs().toStringAsFixed(1)}',
                      style: TextStyle(
                        color: isPositive ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _AgeComparisonCard extends StatelessWidget {
  final BiologicalAge age;

  const _AgeComparisonCard({required this.age});

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AGE SCORE',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 2,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: CircularProgressIndicator(
                    value: age.ageScore / 100,
                    strokeWidth: 8,
                    backgroundColor: Colors.grey.shade800,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      age.ageScore >= 50 ? const Color(0xFF00D47E) : const Color(0xFFFF4B5C),
                    ),
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      age.ageScore.toStringAsFixed(0),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '/ 100',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            age.ageStatus,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

