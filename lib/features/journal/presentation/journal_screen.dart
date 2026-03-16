import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/models/journal_models.dart';
import '../../../core/services/journal_service.dart';
import '../../../core/providers/health_data_provider.dart';
import 'journal_impact_card.dart';

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final JournalService _journalService = JournalService();
  List<JournalEntry> _todayEntries = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    setState(() => _isLoading = true);
    final entries = await _journalService.getTodayEntries();
    setState(() {
      _todayEntries = entries;
      _isLoading = false;
    });
  }

  Future<void> _addEntry(JournalEntryType type) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _AddEntryDialog(type: type),
    );

    if (result != null) {
      final entry = JournalEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        timestamp: DateTime.now(),
        type: type,
        name: result['name'] ?? '',
        amount: result['amount'],
        unit: result['unit'],
      );

      await _journalService.addEntry(entry);
      if (mounted) {
        await _loadEntries();
        
        // Calculate and save impact
        final provider = Provider.of<HealthDataProvider>(context, listen: false);
        final todayEntries = await _journalService.getTodayEntries();
        final impact = await _journalService.calculateImpact(
          date: DateTime.now(),
          entries: todayEntries,
          baselineHRV: provider.currentHRV,
          baselineRecovery: provider.recoveryScore,
          baselineSleep: provider.sleepScore > 0 ? provider.sleepScore.toDouble() : null,
        );
        await _journalService.saveImpact(impact);
      }
    }
  }

  Future<void> _deleteEntry(String id) async {
    await _journalService.deleteEntry(id);
    await _loadEntries();
  }

  Future<JournalImpact?> _getTodayImpact(HealthDataProvider provider) async {
    final todayEntries = await _journalService.getTodayEntries();
    if (todayEntries.isEmpty) return null;
    
    return await _journalService.calculateImpact(
      date: DateTime.now(),
      entries: todayEntries,
      baselineHRV: provider.currentHRV,
      baselineRecovery: provider.recoveryScore,
      baselineSleep: provider.sleepScore > 0 ? provider.sleepScore.toDouble() : null,
    );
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
          'JOURNAL',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 1.5),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: _todayEntries.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.book_outlined, size: 64, color: Colors.grey.shade600),
                              const SizedBox(height: 16),
                              Text(
                                'Today hech narsa qo\'shilmagan',
                                style: TextStyle(color: Colors.grey.shade400, fontSize: 16),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _todayEntries.length + 1, // +1 for impact card
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              // Show impact card at top
                              return Consumer<HealthDataProvider>(
                                builder: (context, provider, _) {
                                  return FutureBuilder<JournalImpact?>(
                                    future: _getTodayImpact(provider),
                                    builder: (context, snapshot) {
                                      if (!snapshot.hasData || snapshot.data == null) {
                                        return const SizedBox.shrink();
                                      }
                                      return JournalImpactCard(impact: snapshot.data!);
                                    },
                                  );
                                },
                              );
                            }
                            final entry = _todayEntries[index - 1];
                            return _JournalEntryCard(
                              entry: entry,
                              onDelete: () => _deleteEntry(entry.id),
                            );
                          },
                        ),
                ),
                _QuickAddButtons(onAdd: _addEntry),
              ],
            ),
    );
  }
}

class _JournalEntryCard extends StatelessWidget {
  final JournalEntry entry;
  final VoidCallback onDelete;

  const _JournalEntryCard({
    required this.entry,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;
    final time = '${entry.timestamp.hour.toString().padLeft(2, '0')}:${entry.timestamp.minute.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                entry.type.icon,
                style: const TextStyle(fontSize: 24),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      entry.type.displayName,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade400,
                      ),
                    ),
                    if (entry.amount != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        '${entry.amount}${entry.unit ?? ''}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade400,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                time,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade400,
                ),
              ),
              const SizedBox(height: 8),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                color: Colors.red,
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickAddButtons extends StatelessWidget {
  final Function(JournalEntryType) onAdd;

  const _QuickAddButtons({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF000000),
        border: Border(
          top: BorderSide(color: Colors.grey.shade800, width: 1),
        ),
      ),
      child: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _QuickAddButton(
              icon: JournalEntryType.coffee.icon,
              label: 'Coffee',
              onTap: () => onAdd(JournalEntryType.coffee),
            ),
            _QuickAddButton(
              icon: JournalEntryType.supplement.icon,
              label: 'Supplement',
              onTap: () => onAdd(JournalEntryType.supplement),
            ),
            _QuickAddButton(
              icon: JournalEntryType.medication.icon,
              label: 'Medication',
              onTap: () => onAdd(JournalEntryType.medication),
            ),
            _QuickAddButton(
              icon: JournalEntryType.vitamin.icon,
              label: 'Vitamin',
              onTap: () => onAdd(JournalEntryType.vitamin),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAddButton extends StatelessWidget {
  final String icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAddButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: const Color(0xFF10141A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                icon,
                style: const TextStyle(fontSize: 24),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddEntryDialog extends StatefulWidget {
  final JournalEntryType type;

  const _AddEntryDialog({required this.type});

  @override
  State<_AddEntryDialog> createState() => _AddEntryDialogState();
}

class _AddEntryDialogState extends State<_AddEntryDialog> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  String? _selectedUnit;

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final units = widget.type == JournalEntryType.coffee
        ? ['ml', 'fincan']
        : widget.type == JournalEntryType.supplement || widget.type == JournalEntryType.vitamin
            ? ['mg', 'g', 'tabletka']
            : ['mg', 'ml', 'tabletka'];

    return AlertDialog(
      backgroundColor: const Color(0xFF10141A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('${widget.type.icon} ${widget.type.displayName} qo\'shish'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Nomi',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Miqdori',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedUnit ?? units.first,
                  decoration: const InputDecoration(
                    labelText: 'Birlik',
                    border: OutlineInputBorder(),
                  ),
                  items: units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                  onChanged: (value) => setState(() => _selectedUnit = value),
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_nameController.text.isNotEmpty) {
              Navigator.pop(context, {
                'name': _nameController.text,
                'amount': _amountController.text.isNotEmpty
                    ? double.tryParse(_amountController.text)
                    : null,
                'unit': _selectedUnit ?? units.first,
              });
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00E0FF),
          ),
          child: const Text('Qo\'shish'),
        ),
      ],
    );
  }
}

