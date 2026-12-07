import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class LocationResult {
  final double lat;
  final double lng;
  final String source;
  const LocationResult(this.lat, this.lng, this.source);
}

class LocationService {
  /// GPS first, then IP-based fallback. Returns null if both fail.
  static Future<LocationResult?> detect() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('location service off');
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        throw Exception('permission denied');
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );
      return LocationResult(pos.latitude, pos.longitude, 'GPS');
    } catch (_) {}

    // Fallback 1
    try {
      final r = await http
          .get(Uri.parse('https://ipwho.is/'))
          .timeout(const Duration(seconds: 8));
      final j = jsonDecode(r.body);
      if (j['success'] == true) {
        return LocationResult((j['latitude'] as num).toDouble(),
            (j['longitude'] as num).toDouble(), 'Network (approx.)');
      }
    } catch (_) {}

    // Fallback 2
    try {
      final r = await http
          .get(Uri.parse('https://ipapi.co/json/'))
          .timeout(const Duration(seconds: 8));
      final j = jsonDecode(r.body);
      return LocationResult((j['latitude'] as num).toDouble(),
          (j['longitude'] as num).toDouble(), 'Network (approx.)');
    } catch (_) {}
    return null;
  }

  /// City + country name for the header (free service, no key).
  static Future<String?> placeName(double lat, double lng) async {
    try {
      final r = await http
          .get(Uri.parse('https://api.bigdatacloud.net/data/reverse-geocode-client'
              '?latitude=$lat&longitude=$lng&localityLanguage=en'))
          .timeout(const Duration(seconds: 8));
      final j = jsonDecode(r.body);
      String pick(String k) => (j[k] ?? '').toString().trim();
      final city = pick('city').isNotEmpty ? pick('city') : pick('locality');
      final country = pick('countryName');
      final parts = [city, country].where((e) => e.isNotEmpty).toList();
      return parts.isEmpty ? null : parts.join(', ');
    } catch (_) {
      return null;
    }
  }
}
