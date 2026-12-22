import 'package:flutter/material.dart';

import '../native.dart';
import '../theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/format.dart';

class UsageScreen extends StatefulWidget {
  final List<InstalledApp> apps;
  final Map<String, List<int>> usage;
  final Map<String, int> limits;
  final bool loading;
  final bool usageAccess;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onOpenUsageAccess;

  const UsageScreen({
    super.key,
    required this.apps,
    required this.usage,
    required this.limits,
    required this.loading,
    required this.usageAccess,
    required this.onRefresh,
    required this.onOpenUsageAccess,
  });

  @override
  State<UsageScreen> createState() => _UsageScreenState();
}

class _UsageScreenState extends State<UsageScreen> {
  bool _weekly = false;

  Map<String, InstalledApp> get _appByPkg => {
        for (final a in widget.apps) a.package: a,
      };

  int _todayTotal() {
    var t = 0;
    for (final v in widget.usage.values) {
      if (v.isNotEmpty) t += v[0];
    }
    return t;
  }

  int _weekTotal() {
    var t = 0;
    for (final v in widget.usage.values) {
      for (final s in v) {
        t += s;
      }
    }
    return t;
  }

  List<int> _dailyTotals() {
    final out = List<int>.filled(7, 0);
    for (final v in widget.usage.values) {
      for (var i = 0; i < 7 && i < v.length; i++) {
        out[i] += v[i];
      }
    }
    return out;
  }

  List<MapEntry<String, int>> _ranked() {
    final entries = <MapEntry<String, int>>[];
    widget.usage.forEach((pkg, days) {
      final total = _weekly
          ? days.fold<int>(0, (a, b) => a + b)
          : (days.isNotEmpty ? days[0] : 0);
      if (total > 0) entries.add(MapEntry(pkg, total));
    });
    entries.sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final ranked = _ranked();
    final todayTotal = _todayTotal();
    final weekTotal = _weekTotal();
    final daily = _dailyTotals();
    final maxDay = daily.fold<int>(1, (a, b) => a > b ? a : b);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: widget.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Usage',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                        color: AppColors.text,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Screen time report',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              _iconButton(Icons.refresh_rounded, widget.onRefresh),
            ],
          ),
          const SizedBox(height: 18),
          if (!widget.usageAccess) _permissionCard(),
          if (!widget.usageAccess) const SizedBox(height: 16),
          _summaryCard(todayTotal, weekTotal, ranked),
          const SizedBox(height: 16),
          _segmented(),
          const SizedBox(height: 16),
          if (_weekly) _weeklyChart(daily, maxDay),
          if (_weekly) const SizedBox(height: 16),
          if (widget.loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          else if (ranked.isEmpty)
            _emptyState()
          else
            ...ranked.map((e) => _appRow(e.key, e.value, ranked.first.value)),
        ],
      ),
    );
  }

  Widget _iconButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.primarySofter,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, size: 20, color: AppColors.primaryDark),
      ),
    );
  }

  Widget _permissionCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primarySofter,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primarySoft),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.lock_open_rounded,
                color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Usage access needed',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Allow APK Blocker to read screen time.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: widget.onOpenUsageAccess,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Allow',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(int todayTotal, int weekTotal, List<MapEntry<String, int>> ranked) {
    final top = ranked.isNotEmpty ? ranked.first : null;
    final topApp = top != null ? _appByPkg[top.key] : null;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0EA5E9), Color(0xFF38BDF8)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.today_rounded, color: Colors.white70, size: 16),
              const SizedBox(width: 6),
              Text(
                'TODAY',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: Colors.white.withOpacity(0.85),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            formatDuration(todayTotal),
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -1.2,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _stat('This week', formatDuration(weekTotal)),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: Colors.white.withOpacity(0.25),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: _stat(
                      'Top app',
                      topApp != null ? topApp.label : '\u2014',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Colors.white.withOpacity(0.8),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _segmented() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.primarySofter,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _segItem('Daily', !_weekly, () => setState(() => _weekly = false)),
          _segItem('Weekly', _weekly, () => setState(() => _weekly = true)),
        ],
      ),
    );
  }

  Widget _segItem(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? AppColors.primaryDark : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _weeklyChart(List<int> daily, int maxDay) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Last 7 days',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 130,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (i) {
                final dayIndex = 6 - i;
                final value = daily[dayIndex];
                final ratio = maxDay == 0 ? 0.0 : value / maxDay;
                final isToday = dayIndex == 0;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        value > 0 ? formatDurationShort(value) : '',
                        style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.textFaint,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: 8 + 78 * ratio,
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          color: isToday
                              ? AppColors.primary
                              : AppColors.primary.withOpacity(0.35),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isToday ? 'Today' : weekdayLabel(dayIndex),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                          color: isToday
                              ? AppColors.primaryDark
                              : AppColors.textFaint,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: AppColors.primarySofter,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(Icons.hourglass_empty_rounded,
              size: 40, color: AppColors.primary),
          SizedBox(height: 12),
          Text(
            'No usage data yet',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Use your phone for a while, then pull down to refresh.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _appRow(String pkg, int seconds, int maxSeconds) {
    final app = _appByPkg[pkg];
    final label = app?.label ?? pkg;
    final limit = widget.limits[pkg] ?? 0;
    final todaySeconds = widget.usage[pkg]?.isNotEmpty == true
        ? widget.usage[pkg]![0]
        : 0;
    final ratio = maxSeconds == 0 ? 0.0 : seconds / maxSeconds;
    final overLimit = limit > 0 && todaySeconds >= limit * 60;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: overLimit ? AppColors.danger.withOpacity(0.4) : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          AppIcon(
            app: app ?? InstalledApp(package: pkg, label: label),
            size: 44,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    Text(
                      formatDuration(seconds),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: overLimit
                            ? AppColors.danger
                            : AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: ratio.clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: AppColors.primarySofter,
                    valueColor: AlwaysStoppedAnimation(
                      overLimit ? AppColors.danger : AppColors.primary,
                    ),
                  ),
                ),
                if (limit > 0) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        overLimit
                            ? Icons.lock_rounded
                            : Icons.timer_outlined,
                        size: 12,
                        color: overLimit
                            ? AppColors.danger
                            : AppColors.textFaint,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        overLimit
                            ? 'Limit reached \u00b7 ${limit}m/day'
                            : '${formatDuration(todaySeconds)} of ${limit}m limit',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: overLimit
                              ? AppColors.danger
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
