import '../models/journal_models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Service to manage journal entries and their health impacts
class JournalService {
  static const String _journalKey = 'journal_entries';
  static const String _impactKey = 'journal_impacts';

  /// Add a journal entry
  Future<void> addEntry(JournalEntry entry) async {
    final entries = await getEntries();
    entries.add(entry);
    await _saveEntries(entries);
  }

  /// Get all journal entries
  Future<List<JournalEntry>> getEntries({DateTime? startDate, DateTime? endDate}) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_journalKey);
    if (jsonString == null) return [];

    final List<dynamic> jsonList = jsonDecode(jsonString);
    final entries = jsonList.map((json) => JournalEntry.fromJson(json)).toList();

    if (startDate != null || endDate != null) {
      return entries.where((entry) {
        if (startDate != null && entry.timestamp.isBefore(startDate)) return false;
        if (endDate != null && entry.timestamp.isAfter(endDate)) return false;
        return true;
      }).toList();
    }

    return entries;
  }

  /// Get entries for today
  Future<List<JournalEntry>> getTodayEntries() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return getEntries(startDate: startOfDay, endDate: endOfDay);
  }

  /// Delete an entry
  Future<void> deleteEntry(String id) async {
    final entries = await getEntries();
    entries.removeWhere((e) => e.id == id);
    await _saveEntries(entries);
  }

  /// Calculate health impact of journal entries
  Future<JournalImpact> calculateImpact({
    required DateTime date,
    required List<JournalEntry> entries,
    required double? baselineHRV,
    required int? baselineRecovery,
    required double? baselineSleep,
  }) async {
    double recoveryImpact = 0.0;
    double sleepImpact = 0.0;
    double hrvImpact = 0.0;

    for (final entry in entries) {
      switch (entry.type) {
        case JournalEntryType.coffee:
          // Coffee: positive short-term, negative for sleep if late
          final hoursUntilSleep = _hoursUntilSleep(entry.timestamp);
          if (hoursUntilSleep < 6) {
            sleepImpact -= 0.15; // Late coffee hurts sleep
            recoveryImpact -= 0.1;
          } else {
            recoveryImpact += 0.05; // Early coffee can help
          }
          break;

        case JournalEntryType.supplement:
          // Supplements like taurine, magnesium
          if (entry.name.toLowerCase().contains('taurine')) {
            recoveryImpact += 0.1;
            hrvImpact += 0.05;
          }
          if (entry.name.toLowerCase().contains('magnesium')) {
            sleepImpact += 0.1;
            recoveryImpact += 0.05;
          }
          break;

        case JournalEntryType.medication:
          // Medications can have various impacts
          sleepImpact -= 0.05;
          break;

        case JournalEntryType.vitamin:
          // Vitamins generally positive
          recoveryImpact += 0.05;
          break;

        case JournalEntryType.other:
          break;
      }
    }

    // Clamp impacts
    recoveryImpact = recoveryImpact.clamp(-1.0, 1.0);
    sleepImpact = sleepImpact.clamp(-1.0, 1.0);
    hrvImpact = hrvImpact.clamp(-1.0, 1.0);

    return JournalImpact(
      date: date,
      recoveryImpact: recoveryImpact,
      sleepImpact: sleepImpact,
      hrvImpact: hrvImpact,
    );
  }

  double _hoursUntilSleep(DateTime entryTime) {
    // Assume sleep time is around 22:00-23:00
    final now = DateTime.now();
    final sleepTime = DateTime(now.year, now.month, now.day, 22, 30);
    if (entryTime.isAfter(sleepTime)) {
      final nextSleepTime = sleepTime.add(const Duration(days: 1));
      return entryTime.difference(nextSleepTime).inHours.abs() / 24.0;
    }
    return sleepTime.difference(entryTime).inHours / 24.0;
  }

  Future<void> _saveEntries(List<JournalEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = entries.map((e) => e.toJson()).toList();
    await prefs.setString(_journalKey, jsonEncode(jsonList));
  }

  /// Save impact data
  Future<void> saveImpact(JournalImpact impact) async {
    final impacts = await getImpacts();
    impacts.removeWhere((i) => 
      i.date.year == impact.date.year &&
      i.date.month == impact.date.month &&
      i.date.day == impact.date.day
    );
    impacts.add(impact);
    await _saveImpacts(impacts);
  }

  /// Get all impacts
  Future<List<JournalImpact>> getImpacts() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_impactKey);
    if (jsonString == null) return [];

    final List<dynamic> jsonList = jsonDecode(jsonString);
    return jsonList.map((json) => JournalImpact(
      date: DateTime.parse(json['date']),
      recoveryImpact: json['recoveryImpact']?.toDouble() ?? 0.0,
      sleepImpact: json['sleepImpact']?.toDouble() ?? 0.0,
      hrvImpact: json['hrvImpact']?.toDouble() ?? 0.0,
      note: json['note'],
    )).toList();
  }

  Future<void> _saveImpacts(List<JournalImpact> impacts) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = impacts.map((i) => i.toJson()).toList();
    await prefs.setString(_impactKey, jsonEncode(jsonList));
  }
}

