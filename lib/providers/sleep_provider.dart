import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/sleep_record.dart';

class SleepProvider extends ChangeNotifier {
  List<SleepRecord> _records = [];
  bool _soundEnabled = true;
  bool _autoPlaySheep = false;
  double _autoPlaySpeed = 3.0; // seconds per sheep
  double _sleepTargetHours = 8.0;

  List<SleepRecord> get records => _records;
  bool get soundEnabled => _soundEnabled;
  bool get autoPlaySheep => _autoPlaySheep;
  double get autoPlaySpeed => _autoPlaySpeed;
  double get sleepTargetHours => _sleepTargetHours;

  SleepProvider() {
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load settings
      _soundEnabled = prefs.getBool('soundEnabled') ?? true;
      _autoPlaySheep = prefs.getBool('autoPlaySheep') ?? false;
      _autoPlaySpeed = prefs.getDouble('autoPlaySpeed') ?? 3.0;
      _sleepTargetHours = prefs.getDouble('sleepTargetHours') ?? 8.0;

      // Load sleep records
      final recordsJson = prefs.getStringList('sleepRecords') ?? [];
      _records = recordsJson.map((item) => SleepRecord.fromJson(item)).toList();
      _records.sort((a, b) => b.date.compareTo(a.date)); // descending order (newest first)
      
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading sleep data: $e');
    }
  }

  Future<void> addRecord(SleepRecord record) async {
    _records.insert(0, record);
    notifyListeners();
    await _saveRecords();
  }

  Future<void> deleteRecord(String id) async {
    _records.removeWhere((record) => record.id == id);
    notifyListeners();
    await _saveRecords();
  }

  Future<void> clearAllRecords() async {
    _records.clear();
    notifyListeners();
    await _saveRecords();
  }

  Future<void> _saveRecords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final recordsJson = _records.map((item) => item.toJson()).toList();
      await prefs.setStringList('sleepRecords', recordsJson);
    } catch (e) {
      debugPrint('Error saving sleep records: $e');
    }
  }

  Future<void> setSoundEnabled(bool enabled) async {
    _soundEnabled = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('soundEnabled', enabled);
  }

  Future<void> setAutoPlaySheep(bool enabled) async {
    _autoPlaySheep = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('autoPlaySheep', enabled);
  }

  Future<void> setAutoPlaySpeed(double speed) async {
    _autoPlaySpeed = speed;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('autoPlaySpeed', speed);
  }

  Future<void> setSleepTargetHours(double hours) async {
    _sleepTargetHours = hours;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('sleepTargetHours', hours);
  }
}
