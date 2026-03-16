/// Journal Models - Coffee, Supplements, Medications tracking

class JournalEntry {
  final String id;
  final DateTime timestamp;
  final JournalEntryType type;
  final String name;
  final double? amount;
  final String? unit;
  final Map<String, dynamic>? metadata;

  JournalEntry({
    required this.id,
    required this.timestamp,
    required this.type,
    required this.name,
    this.amount,
    this.unit,
    this.metadata,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'timestamp': timestamp.toIso8601String(),
    'type': type.name,
    'name': name,
    'amount': amount,
    'unit': unit,
    'metadata': metadata,
  };

  factory JournalEntry.fromJson(Map<String, dynamic> json) => JournalEntry(
    id: json['id'],
    timestamp: DateTime.parse(json['timestamp']),
    type: JournalEntryType.values.firstWhere(
      (e) => e.name == json['type'],
      orElse: () => JournalEntryType.other,
    ),
    name: json['name'],
    amount: json['amount']?.toDouble(),
    unit: json['unit'],
    metadata: json['metadata'],
  );
}

enum JournalEntryType {
  coffee,
  supplement,
  medication,
  vitamin,
  other;

  String get displayName {
    switch (this) {
      case JournalEntryType.coffee:
        return 'Coffee';
      case JournalEntryType.supplement:
        return 'Supplement';
      case JournalEntryType.medication:
        return 'Medication';
      case JournalEntryType.vitamin:
        return 'Vitamin';
      case JournalEntryType.other:
        return 'Other';
    }
  }

  String get icon {
    switch (this) {
      case JournalEntryType.coffee:
        return '☕';
      case JournalEntryType.supplement:
        return '💊';
      case JournalEntryType.medication:
        return '💉';
      case JournalEntryType.vitamin:
        return '🧪';
      case JournalEntryType.other:
        return '📝';
    }
  }
}

class JournalImpact {
  final DateTime date;
  final double recoveryImpact; // -1.0 to 1.0
  final double sleepImpact; // -1.0 to 1.0
  final double hrvImpact; // -1.0 to 1.0
  final String? note;

  JournalImpact({
    required this.date,
    this.recoveryImpact = 0.0,
    this.sleepImpact = 0.0,
    this.hrvImpact = 0.0,
    this.note,
  });

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'recoveryImpact': recoveryImpact,
    'sleepImpact': sleepImpact,
    'hrvImpact': hrvImpact,
    'note': note,
  };
}

