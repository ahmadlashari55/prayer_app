import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/user_data_service.dart';

class CalcMethod {
  final String label;
  final String short;
  final CalculationMethod method;
  const CalcMethod(this.label, this.short, this.method);
}

const calcMethods = <String, CalcMethod>{
  'karachi': CalcMethod('University of Islamic Sciences, Karachi', 'Karachi',
      CalculationMethod.karachi),
  'mwl': CalcMethod('Muslim World League', 'MWL',
      CalculationMethod.muslim_world_league),
  'isna': CalcMethod('ISNA (North America)', 'ISNA',
      CalculationMethod.north_america),
  'umm': CalcMethod('Umm al-Qura (Makkah)', 'Umm al-Qura',
      CalculationMethod.umm_al_qura),
};

class NextPrayer {
  final String name;
  final DateTime time;
  const NextPrayer(this.name, this.time);
}

class AppState extends ChangeNotifier {
  String? userName;
  bool ready = false;
  ThemeMode themeMode = ThemeMode.light; // Naya: Theme Mode

  String methodKey = 'karachi';
  String fiqh = 'hanafi';

  bool locating = false;
  String? locError;
  String locSource = '';
  String? placeName;
  Coordinates? coords;
  PrayerTimes? times;
  int _day = -1;

  CalculationParameters get params {
    CalculationParameters p;
    if (fiqh == 'jafria') {
      p = CalculationMethod.other.getParameters();
      p.fajrAngle = 16.0;
      p.ishaAngle = 14.0;
      p.maghribAngle = 4.0;
    } else {
      p = calcMethods[methodKey]!.method.getParameters();
      p.madhab = (fiqh == 'hanafi') ? Madhab.hanafi : Madhab.shafi;
    }
    return p;
  }

  Future<void> boot() async {
    final p = await SharedPreferences.getInstance();
    final key = p.getString('calc_method');
    if (key != null && calcMethods.containsKey(key)) methodKey = key;
    fiqh = p.getString('fiqh') ?? 'hanafi';
    
    // Theme load karein
    final isDark = p.getBool('dark_mode') ?? false;
    themeMode = isDark ? ThemeMode.dark : ThemeMode.light;

    userName = await Auth.current();

    final lat = p.getDouble('lat'), lng = p.getDouble('lng');
    if (lat != null && lng != null) {
      coords = Coordinates(lat, lng);
      placeName = p.getString('place');
      locSource = 'Last known';
      times = PrayerTimes.today(coords!, params);
      _day = DateTime.now().day;
    }
    ready = true;
    notifyListeners();
    if (userName != null) {
      locate();
      _loadCloud();
    }
  }

  // Theme Toggle function
  Future<void> toggleTheme() async {
    themeMode = themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    (await SharedPreferences.getInstance()).setBool('dark_mode', themeMode == ThemeMode.dark);
    notifyListeners();
  }

  void setUser(String? name) {
    userName = name;
    notifyListeners();
    if (name != null) {
      locate();
      _loadCloud();
    }
  }

  Future<void> _loadCloud() async {
    final d = await UserDataService.load();
    if (d == null) return;
    final m = d['method'], f = d['fiqh'];
    var changed = false;
    if (m is String && calcMethods.containsKey(m) && m != methodKey) {
      methodKey = m;
      changed = true;
    }
    if (f is String && f != fiqh) {
      fiqh = f;
      changed = true;
    }
    if (!changed) return;
    final p = await SharedPreferences.getInstance();
    await p.setString('calc_method', methodKey);
    await p.setString('fiqh', fiqh);
    await _compute();
  }

  Future<void> locate() async {
    if (locating) return;
    locating = true;
    locError = null;
    notifyListeners();

    final r = await LocationService.detect();
    final p = await SharedPreferences.getInstance();
    if (r != null) {
      coords = Coordinates(r.lat, r.lng);
      locSource = r.source;
      await p.setDouble('lat', r.lat);
      await p.setDouble('lng', r.lng);
      await _compute();
      final name = await LocationService.placeName(r.lat, r.lng);
      if (name != null) {
        placeName = name;
        await p.setString('place', name);
      }
    } else if (coords == null) {
      locError = 'Could not detect your location.\n'
          'Turn on GPS, allow location permission and try again.';
    }
    locating = false;
    notifyListeners();
  }

  Future<void> setMethod(String key) async {
    methodKey = key;
    (await SharedPreferences.getInstance()).setString('calc_method', key);
    UserDataService.saveSettings(method: methodKey, fiqh: fiqh);
    await _compute();
  }

  Future<void> setFiqh(String f) async {
    fiqh = f;
    (await SharedPreferences.getInstance()).setString('fiqh', f);
    UserDataService.saveSettings(method: methodKey, fiqh: fiqh);
    await _compute();
  }

  Future<void> _compute() async {
    final c = coords;
    if (c == null) return;
    times = PrayerTimes.today(c, params);
    _day = DateTime.now().day;
    notifyListeners();
    try {
      await NotificationService.scheduleAzan(c, params);
    } catch (_) {}
  }

  void checkDay() {
    if (coords != null && DateTime.now().day != _day) _compute();
  }

  NextPrayer? nextPrayer() {
    final c = coords, t = times;
    if (c == null || t == null) return null;
    final now = DateTime.now();
    final today = {
      'Fajr': t.fajr,
      'Dhuhr': t.dhuhr,
      'Asr': t.asr,
      'Maghrib': t.maghrib,
      'Isha': t.isha,
    };
    for (final e in today.entries) {
      if (e.value.isAfter(now)) return NextPrayer(e.key, e.value);
    }
    final tomorrow = PrayerTimes(
        c, DateComponents.from(now.add(const Duration(days: 1))), params);
    return NextPrayer('Fajr', tomorrow.fajr);
  }
}