import 'package:flutter/material.dart';
import '../../../core/models/journal_models.dart';

class JournalImpactCard extends StatelessWidget {
  final JournalImpact impact;

  const JournalImpactCard({super.key, required this.impact});

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF00E0FF).withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.insights, color: Color(0xFF00E0FF), size: 20),
              const SizedBox(width: 8),
              const Text(
                'Sog\'liqqa ta\'siri',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _ImpactItem(
                label: 'Recovery',
                value: impact.recoveryImpact,
              ),
              _ImpactItem(
                label: 'Sleep',
                value: impact.sleepImpact,
              ),
              _ImpactItem(
                label: 'HRV',
                value: impact.hrvImpact,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ImpactItem extends StatelessWidget {
  final String label;
  final double value;

  const _ImpactItem({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = value > 0;
    final color = isPositive ? Colors.green : Colors.red;

    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade400,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${isPositive ? '+' : ''}${(value * 100).toStringAsFixed(0)}%',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}

