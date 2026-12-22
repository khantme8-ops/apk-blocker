import 'package:flutter/material.dart';

import '../native.dart';
import '../theme.dart';
import 'usage_screen.dart';
import 'limits_screen.dart';
import 'settings_screen.dart';
import 'sleep_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  List<InstalledApp> _apps = [];
  Map<String, List<int>> _usage = {};
  Map<String, int> _limits = {};
  bool _loading = true;
  bool _usageAccess = false;
  bool _accessibility = false;
  Map<String, dynamic> _sleepSchedule = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        NativeBridge.getApps(),
        NativeBridge.getUsage(7),
        NativeBridge.getLimits(),
        NativeBridge.hasUsageAccess(),
        NativeBridge.isAccessibilityOn(),
        NativeBridge.getSleepSchedule(),
      ]);
      if (!mounted) return;
      setState(() {
        _apps = results[0] as List<InstalledApp>;
        _usage = results[1] as Map<String, List<int>>;
        _limits = results[2] as Map<String, int>;
        _usageAccess = results[3] as bool;
        _accessibility = results[4] as bool;
        _sleepSchedule = results[5] as Map<String, dynamic>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _saveSleepSchedule(Map<String, dynamic> schedule) async {
    await NativeBridge.setSleepSchedule(schedule);
    if (!mounted) return;
    setState(() => _sleepSchedule = schedule);
  }

  Future<void> _setLimit(String pkg, int minutes) async {
    final next = Map<String, int>.from(_limits);
    if (minutes <= 0) {
      next.remove(pkg);
    } else {
      next[pkg] = minutes;
    }
    setState(() => _limits = next);
    await NativeBridge.setLimits(next);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      UsageScreen(
        apps: _apps,
        usage: _usage,
        limits: _limits,
        loading: _loading,
        usageAccess: _usageAccess,
        onRefresh: _load,
        onOpenUsageAccess: () async {
          await NativeBridge.openUsageAccess();
        },
      ),
      LimitsScreen(
        apps: _apps,
        usage: _usage,
        limits: _limits,
        loading: _loading,
        onSetLimit: _setLimit,
        onRefresh: _load,
      ),
      SleepScreen(
        apps: _apps,
        schedule: _sleepSchedule,
        onSave: _saveSleepSchedule,
      ),
      SettingsScreen(
        usageAccess: _usageAccess,
        accessibility: _accessibility,
        onRefresh: _load,
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: _index, children: pages),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                _navItem(0, Icons.bar_chart_rounded, 'Usage'),
                _navItem(1, Icons.nightlight_round, 'Sleep'),
                _navItem(2, Icons.timer_outlined, 'Limits'),
                _navItem(3, Icons.settings_outlined, 'Settings'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int i, IconData icon, String label) {
    final active = _index == i;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _index = i),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              decoration: BoxDecoration(
                color: active ? AppColors.primarySoft : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                icon,
                size: 22,
                color: active ? AppColors.primaryDark : AppColors.textFaint,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppColors.primaryDark : AppColors.textFaint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
