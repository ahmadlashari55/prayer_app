import 'dart:async';
import 'dart:ui' show FontFeature;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme.dart';

const _weekdays = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
];
const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
  'September', 'October', 'November', 'December'
];

String fmtTime(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour >= 12 ? 'PM' : 'AM'}';
}

String _two(int n) => n.toString().padLeft(2, '0');

String _countdown(Duration d) {
  if (d.isNegative) d = Duration.zero;
  return '${_two(d.inHours)}:${_two(d.inMinutes % 60)}:${_two(d.inSeconds % 60)}';
}

class _Entry {
  final String name;
  final DateTime time;
  final IconData icon;
  const _Entry(this.name, this.time, this.icon);
}

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});
  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  Timer? _timer;
  int _view = 0; // 0 = Fard, 1 = Other

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      context.read<AppState>().checkDay();
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _openSettings() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      builder: (_) => const _SettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = s.times;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (t == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: s.locError != null
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.location_off_outlined,
                      size: 60, color: isDark ? Colors.white54 : AppColors.muted),
                  const SizedBox(height: 14),
                  Text(s.locError!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: isDark ? Colors.white70 : AppColors.muted)),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                      onPressed: s.locate,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try again')),
                ])
              : const Column(mainAxisSize: MainAxisSize.min, children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Detecting your location…'),
                ]),
        ),
      );
    }

    final next = s.nextPrayer()!;
    final now = DateTime.now();
    
    final tahajjudStart = t.isha.add(Duration(minutes: (t.fajr.difference(t.isha).inMinutes * 0.66).round()));
    final ishraq = t.sunrise.add(const Duration(minutes: 15));
    final chasht = t.sunrise.add(Duration(minutes: (t.dhuhr.difference(t.sunrise).inMinutes * 0.5).round()));
    final dahwa = t.dhuhr.subtract(const Duration(minutes: 45));
    final avoidDelay = t.maghrib.subtract(const Duration(minutes: 10));

    final fardRows = [
      _Entry('Fajr', t.fajr, Icons.nights_stay_outlined),
      _Entry('Dhuhr', t.dhuhr, Icons.wb_sunny_outlined),
      _Entry('Asr', t.asr, Icons.brightness_6_outlined),
      _Entry('Maghrib', t.maghrib, Icons.wb_twilight),
      _Entry('Isha', t.isha, Icons.nightlight_round),
    ];

    final otherRows = [
      _Entry('Tahajjud', tahajjudStart, Icons.auto_awesome),
      _Entry('Sunrise', t.sunrise, Icons.light_mode_outlined),
      _Entry('Ishraq', ishraq, Icons.wb_sunny),
      _Entry('Chasht', chasht, Icons.wb_sunny_outlined),
      _Entry('Dahwa-e-Kubra', dahwa, Icons.access_time),
      _Entry('Avoid Delay (Makrooh)', avoidDelay, Icons.warning_amber_rounded),
    ];

    final activeRows = _view == 0 ? fardRows : otherRows;
    final approx = s.locSource.contains('approx');
    final method = calcMethods[s.methodKey]!;

    return RefreshIndicator(
      onRefresh: s.locate,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.dark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x33053B2A),
                    blurRadius: 18,
                    offset: Offset(0, 8))
              ],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.location_on_outlined,
                    color: Colors.white70, size: 18),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(s.placeName ?? 'Your location',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                ),
                if (s.locating)
                  const Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white70)),
                  ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Settings',
                  icon: const Icon(Icons.tune, color: Colors.white),
                  onPressed: _openSettings,
                ),
              ]),
              Text(
                '${_weekdays[now.weekday - 1]}, ${now.day} ${_months[now.month - 1]} ${now.year}',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 20),
              const Text('NEXT PRAYER',
                  style: TextStyle(
                      color: AppColors.gold,
                      letterSpacing: 1.6,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(next.name,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w700)),
              Text(_countdown(next.time.difference(now)),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 44,
                      fontWeight: FontWeight.w300,
                      fontFeatures: [FontFeature.tabularFigures()])),
              Text('at ${fmtTime(next.time)}',
                  style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _Chip(s.locSource.isEmpty ? 'Location' : s.locSource),
                _Chip('Method: ${method.short}'),
                _Chip('Fiqh: ${s.fiqh.toUpperCase()}'),
              ]),
            ]),
          ),
          if (approx)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Using approximate location. Allow location access for exact times.',
                style: TextStyle(color: Colors.orange.shade800, fontSize: 12.5),
              ),
            ),
          const SizedBox(height: 18),

          // TABS
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withAlpha(20) : Colors.black.withAlpha(10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _view = 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _view == 0 ? const Color(0xFF76B584) : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Fard Times',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _view == 0 ? Colors.white : (isDark ? Colors.white70 : AppColors.muted),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _view = 1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _view == 1 ? const Color(0xFF76B584) : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Other Times',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _view == 1 ? Colors.white : (isDark ? Colors.white70 : AppColors.muted),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          for (final e in activeRows)
            _PrayerTile(
              entry: e,
              passed: e.time.isBefore(now),
              isNext: e.time == next.time,
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  const _Chip(this.text);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
            color: Colors.white.withAlpha(35),
            borderRadius: BorderRadius.circular(20)),
        child: Text(text,
            style: const TextStyle(color: Colors.white, fontSize: 12)),
      );
}

class _PrayerTile extends StatelessWidget {
  final _Entry entry;
  final bool passed, isNext;
  const _PrayerTile(
      {required this.entry, required this.passed, required this.isNext});

  @override
  Widget build(BuildContext context) {
    final faded = passed && !isNext;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: cardDecoration(
        context,
        color: isNext ? AppColors.primary.withAlpha(22) : null,
        border: isNext ? AppColors.primary : null,
      ),
      child: Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
              color: isNext
                  ? AppColors.primary
                  : AppColors.primary.withAlpha(faded ? 14 : 28),
              shape: BoxShape.circle),
          child: Icon(entry.icon,
              size: 22, color: isNext ? Colors.white : AppColors.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(entry.name,
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: faded ? (isDark ? Colors.white38 : AppColors.muted) : (isDark ? Colors.white : AppColors.ink))),
        ),
        if (isNext)
          Container(
            margin: const EdgeInsets.only(right: 10),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
                color: AppColors.gold, borderRadius: BorderRadius.circular(8)),
            child: const Text('NEXT',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          ),
        Text(fmtTime(entry.time),
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: faded ? (isDark ? Colors.white38 : AppColors.muted) : (isDark ? Colors.white : AppColors.ink))),
        if (faded)
          const Padding(
            padding: EdgeInsets.only(left: 8),
            child: Icon(Icons.check_circle, size: 18, color: Color(0xFF8FBFA9)),
          ),
      ]),
    );
  }
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Prayer settings',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: isDark ? Colors.white : AppColors.ink)),
          const SizedBox(height: 4),
          Text('Select Fiqh and Calculation method.',
              style: TextStyle(color: isDark ? Colors.white70 : AppColors.muted, fontSize: 13)),
          const SizedBox(height: 18),
          
          Text('Fiqh (School of Thought)',
              style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.white : AppColors.ink)),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'hanafi', label: Text('Hanafi')),
                ButtonSegment(value: 'shafi', label: Text('Shafi')),
                ButtonSegment(value: 'jafria', label: Text('Jafria')),
              ],
              selected: {s.fiqh},
              onSelectionChanged: (v) => s.setFiqh(v.first),
            ),
          ),
          
          const SizedBox(height: 18),
          Text('Calculation method',
              style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.white : AppColors.ink)),
          const SizedBox(height: 8),
          for (final e in calcMethods.entries)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              selected: s.methodKey == e.key,
              selectedTileColor: AppColors.primary.withAlpha(22),
              title: Text(e.value.label, style: TextStyle(color: isDark ? Colors.white : AppColors.ink)),
              trailing: s.methodKey == e.key
                  ? const Icon(Icons.check_circle, color: AppColors.primary)
                  : null,
              onTap: () => s.setMethod(e.key),
            ),
        ]),
      ),
    );
  }
}