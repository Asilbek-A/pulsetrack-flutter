import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/models/plan_models.dart';
import '../../../core/services/plan_service.dart';
import '../../../core/providers/health_data_provider.dart';

class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  final PlanService _planService = PlanService();
  UserPlan? _plan;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPlan();
  }

  Future<void> _loadPlan() async {
    final plan = await _planService.getPlan();
    setState(() {
      _plan = plan;
      _isLoading = false;
    });
  }

  Future<void> _updatePlan(UserPlan newPlan) async {
    await _planService.savePlan(newPlan);
    setState(() => _plan = newPlan);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'MY PLAN',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 1.5),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _plan == null
              ? const Center(child: Text('Plan topilmadi'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _WeightGoalCard(
                        plan: _plan!,
                        onUpdate: _updatePlan,
                      ),
                      const SizedBox(height: 16),
                      _CalorieGoalCard(
                        plan: _plan!,
                        onUpdate: _updatePlan,
                      ),
                      const SizedBox(height: 16),
                      _FocusAreasCard(
                        plan: _plan!,
                        onUpdate: _updatePlan,
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _WeightGoalCard extends StatelessWidget {
  final UserPlan plan;
  final Function(UserPlan) onUpdate;

  const _WeightGoalCard({
    required this.plan,
    required this.onUpdate,
  });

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
            'WEIGHT GOAL',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 2,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 16),
          ...WeightGoal.values.map((goal) {
            final isSelected = plan.weightGoal == goal;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: () {
                  onUpdate(UserPlan(
                    weightGoal: goal,
                    dailyCalorieGoal: plan.dailyCalorieGoal,
                    targetWeight: plan.targetWeight,
                    weeklyWeightChangeGoal: plan.weeklyWeightChangeGoal,
                    focusAreas: plan.focusAreas,
                  ));
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF00E0FF).withOpacity(0.2)
                        : const Color(0xFF000000),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? const Color(0xFF00E0FF) : Colors.transparent,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: Text(goal.displayName)),
                      if (isSelected)
                        const Icon(Icons.check_circle, color: Color(0xFF00E0FF)),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _CalorieGoalCard extends StatelessWidget {
  final UserPlan plan;
  final Function(UserPlan) onUpdate;

  const _CalorieGoalCard({
    required this.plan,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;
    final provider = Provider.of<HealthDataProvider>(context);
    final bmr = provider.userProfile.bmr;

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
            'DAILY CALORIE GOAL',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 2,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${plan.dailyCalorieGoal.toStringAsFixed(0)} kcal',
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'BMR: ${bmr.toStringAsFixed(0)} kcal',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => _showCalorieDialog(context, plan, onUpdate, bmr),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00E0FF),
            ),
            child: const Text('O\'zgartirish'),
          ),
        ],
      ),
    );
  }

  void _showCalorieDialog(
    BuildContext context,
    UserPlan plan,
    Function(UserPlan) onUpdate,
    double bmr,
  ) {
    final controller = TextEditingController(text: plan.dailyCalorieGoal.toStringAsFixed(0));

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF10141A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Kaloriya maqsadi'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Kunlik kaloriya',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Bekor'),
          ),
          ElevatedButton(
            onPressed: () {
              final calories = double.tryParse(controller.text);
              if (calories != null && calories > 0) {
                onUpdate(UserPlan(
                  weightGoal: plan.weightGoal,
                  dailyCalorieGoal: calories,
                  targetWeight: plan.targetWeight,
                  weeklyWeightChangeGoal: plan.weeklyWeightChangeGoal,
                  focusAreas: plan.focusAreas,
                ));
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00E0FF),
            ),
            child: const Text('Saqlash'),
          ),
        ],
      ),
    );
  }
}

class _FocusAreasCard extends StatelessWidget {
  final UserPlan plan;
  final Function(UserPlan) onUpdate;

  const _FocusAreasCard({
    required this.plan,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;
    final areas = ['Recovery', 'Sleep', 'Strain', 'HRV', 'Activity'];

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
            'FOCUS AREAS',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 2,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: areas.map((area) {
              final isSelected = plan.focusAreas.contains(area);
              return FilterChip(
                label: Text(area),
                selected: isSelected,
                onSelected: (selected) {
                  final newAreas = List<String>.from(plan.focusAreas);
                  if (selected) {
                    newAreas.add(area);
                  } else {
                    newAreas.remove(area);
                  }
                  onUpdate(UserPlan(
                    weightGoal: plan.weightGoal,
                    dailyCalorieGoal: plan.dailyCalorieGoal,
                    targetWeight: plan.targetWeight,
                    weeklyWeightChangeGoal: plan.weeklyWeightChangeGoal,
                    focusAreas: newAreas,
                  ));
                },
                selectedColor: const Color(0xFF00E0FF).withOpacity(0.3),
                checkmarkColor: const Color(0xFF00E0FF),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

