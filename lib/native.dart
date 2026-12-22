import 'dart:convert';
import 'package:flutter/services.dart';

class InstalledApp {
  final String package;
  final String label;
  final String? iconBase64;

  InstalledApp({required this.package, required this.label, this.iconBase64});
}

class NativeBridge {
  static const _ch = MethodChannel('apk_blocker/native');

  static Future<List<InstalledApp>> getApps() async {
    final res = await _ch.invokeMethod<List<dynamic>>('getApps');
    if (res == null) return [];
    return res.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return InstalledApp(
        package: m['package'] as String,
        label: m['label'] as String,
        iconBase64: m['icon'] as String?,
      );
    }).toList();
  }

  /// Returns map package -> list of seconds, index 0 = today, 1 = yesterday ...
  static Future<Map<String, List<int>>> getUsage(int days) async {
    final res = await _ch.invokeMethod<Map<dynamic, dynamic>>('getUsage', {'days': days});
    final out = <String, List<int>>{};
    if (res == null) return out;
    res.forEach((k, v) {
      final list = (v as List).map((e) => (e as num).toInt()).toList();
      out[k.toString()] = list;
    });
    return out;
  }

  static Future<bool> hasUsageAccess() async =>
      await _ch.invokeMethod<bool>('hasUsageAccess') ?? false;

  static Future<void> openUsageAccess() async =>
      await _ch.invokeMethod('openUsageAccess');

  static Future<bool> hasOverlay() async =>
      await _ch.invokeMethod<bool>('hasOverlay') ?? false;

  static Future<void> openOverlay() async => await _ch.invokeMethod('openOverlay');

  static Future<bool> isAccessibilityOn() async =>
      await _ch.invokeMethod<bool>('isAccessibilityOn') ?? false;

  static Future<void> openAccessibility() async =>
      await _ch.invokeMethod('openAccessibility');

  static Future<Map<String, int>> getLimits() async {
    final raw = await _ch.invokeMethod<String>('getLimits') ?? '{}';
    final m = jsonDecode(raw) as Map<String, dynamic>;
    return m.map((k, v) => MapEntry(k, (v as num).toInt()));
  }

  static Future<void> setLimits(Map<String, int> limits) async {
    await _ch.invokeMethod('setLimits', {'json': jsonEncode(limits)});
  }

  static Future<Map<String, dynamic>> getSleepSchedule() async {
    final raw = await _ch.invokeMethod<String>('getSleepSchedule') ?? '{}';
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  static Future<void> setSleepSchedule(Map<String, dynamic> schedule) async {
    await _ch.invokeMethod('setSleepSchedule', {'json': jsonEncode(schedule)});
  }

  static Future<int> getTodayUsage(String package) async =>
      await _ch.invokeMethod<int>('getTodayUsage', {'package': package}) ?? 0;

  static Future<String> getAppLabel(String package) async =>
      await _ch.invokeMethod<String>('getAppLabel', {'package': package}) ?? package;
}
