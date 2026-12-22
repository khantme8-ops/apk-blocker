import 'package:flutter/material.dart';

import '../native.dart';
import '../theme.dart';
import '../widgets/app_icon.dart';

class SleepScreen extends StatefulWidget {
  final List<InstalledApp> apps;
  final Map<String, dynamic> schedule;
  final Future<void> Function(Map<String, dynamic>) onSave;

  const SleepScreen({super.key, required this.apps, required this.schedule, required this.onSave});

  @override
  State<SleepScreen> createState() => _SleepScreenState();
}

class _SleepScreenState extends State<SleepScreen> {
  late bool _enabled;
  late int _start;
  late int _end;
  late Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(covariant SleepScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.schedule != widget.schedule) _read();
  }

  void _read() {
    _enabled = widget.schedule['enabled'] == true;
    _start = (widget.schedule['startMinutes'] as num?)?.toInt() ?? 22 * 60;
    _end = (widget.schedule['endMinutes'] as num?)?.toInt() ?? 6 * 60;
    _selected = ((widget.schedule['packages'] as List?) ?? []).map((e) => e.toString()).toSet();
  }

  Future<void> _save() async {
    await widget.onSave({'enabled': _enabled, 'startMinutes': _start, 'endMinutes': _end, 'packages': _selected.toList()});
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sleep Mode updated')));
  }

  String _time(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    final hour = h % 12 == 0 ? 12 : h % 12;
    return '$hour:${m.toString().padLeft(2, '0')} ${h >= 12 ? 'PM' : 'AM'}';
  }

  Future<void> _pickTime(bool start) async {
    final initial = TimeOfDay(hour: (start ? _start : _end) ~/ 60, minute: (start ? _start : _end) % 60);
    final picked = await showTimePicker(context: context, initialTime: initial, builder: (context, child) => Theme(data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: AppColors.primary)), child: child!));
    if (picked == null) return;
    setState(() { if (start) _start = picked.hour * 60 + picked.minute; else _end = picked.hour * 60 + picked.minute; });
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final chosen = widget.apps.where((a) => _selected.contains(a.package)).toList();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
      children: [
        const Text('Sleep Mode', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -.7, color: AppColors.text)),
        const SizedBox(height: 2),
        const Text('Protect your wind-down routine', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
        const SizedBox(height: 18),
        _hero(chosen.length),
        const SizedBox(height: 14),
        _scheduleCard(),
        const SizedBox(height: 14),
        _appsCard(chosen),
      ],
    );
  }

  Widget _hero(int count) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF111827), Color(0xFF312E81)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(26), boxShadow: [BoxShadow(color: const Color(0xFF312E81).withOpacity(.2), blurRadius: 24, offset: const Offset(0, 10))]),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Container(width: 44, height: 44, decoration: BoxDecoration(color: Colors.white.withOpacity(.12), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.nightlight_round, color: Color(0xFFC4B5FD))), const Spacer(), Switch.adaptive(value: _enabled, onChanged: (v) async { setState(() => _enabled = v); await _save(); }, activeColor: const Color(0xFFA78BFA))]),
      const SizedBox(height: 22),
      Text(_enabled ? 'Sleep Mode is on' : 'Sleep Mode is off', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text(_enabled ? '${_time(_start)} — ${_time(_end)}  ·  $count apps protected' : 'Set a quiet window for your evenings.', style: TextStyle(color: Colors.white.withOpacity(.68), fontSize: 13)),
    ]),
  );

  Widget _scheduleCard() => _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Your quiet window', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
    const SizedBox(height: 4),
    const Text('Apps are blocked automatically during this time.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
    const SizedBox(height: 16),
    Row(children: [Expanded(child: _timeTile('START', _time(_start), () => _pickTime(true))), const SizedBox(width: 10), const Icon(Icons.arrow_forward_rounded, color: AppColors.textFaint), const SizedBox(width: 10), Expanded(child: _timeTile('END', _time(_end), () => _pickTime(false)))]),
  ]));

  Widget _appsCard(List<InstalledApp> chosen) => _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Apps to pause', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)), SizedBox(height: 4), Text('Choose the distractions you want out of reach.', style: TextStyle(fontSize: 12, color: AppColors.textMuted))])), Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(10)), child: Text('${chosen.length} selected', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primaryDark)))]),
    const SizedBox(height: 12),
    if (widget.apps.isEmpty) const Text('Allow Usage Access to see your apps.', style: TextStyle(color: AppColors.textMuted, fontSize: 13)) else ...widget.apps.map((app) => _appRow(app)),
  ]));

  Widget _appRow(InstalledApp app) { final selected = _selected.contains(app.package); return InkWell(onTap: () async { setState(() { if (selected) { _selected.remove(app.package); } else { _selected.add(app.package); } }); await _save(); }, borderRadius: BorderRadius.circular(14), child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [AppIcon(app: app, size: 38), const SizedBox(width: 11), Expanded(child: Text(app.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))), AnimatedContainer(duration: const Duration(milliseconds: 180), width: 25, height: 25, decoration: BoxDecoration(color: selected ? AppColors.primary : Colors.transparent, border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: 1.5), shape: BoxShape.circle), child: selected ? const Icon(Icons.check_rounded, size: 17, color: Colors.white) : null)]))); }

  Widget _timeTile(String label, String value, VoidCallback onTap) => InkWell(onTap: onTap, borderRadius: BorderRadius.circular(16), child: Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.primarySofter, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1, color: AppColors.textFaint)), const SizedBox(height: 5), Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primaryDark))])));
  Widget _card(Widget child) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: AppColors.border), boxShadow: [BoxShadow(color: Colors.black.withOpacity(.025), blurRadius: 12, offset: const Offset(0, 4))]), child: child);
}
