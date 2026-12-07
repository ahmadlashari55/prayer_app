import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class Mosque {
  final String name;
  final double lat;
  final double lng;
  final double distanceM;
  const Mosque(this.name, this.lat, this.lng, this.distanceM);
}

class MosqueResult {
  final List<Mosque> mosques;
  final String server;
  const MosqueResult(this.mosques, this.server);
}

/// Finds mosques.
/// - Web: Google Places API (New) — CORS supported.
/// - Android/iOS: OpenStreetMap Overpass API — no CORS restriction.
class MosqueService {
  // Aapki Google API key yahan add ho chuki hai
  static const _googleApiKey = 'AIzaSyB8biWWUhFeKI3k5LHlIQ4yr2Zp4UTZJmM';

  static const _overpassServers = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
    'https://overpass.private.coffee/api/interpreter',
  ];

  static final Map<String, MosqueResult> _cache = {};

  static Future<MosqueResult> nearby(double lat, double lng, double radiusM) async {
    final r = radiusM.round();
    final key = '${lat.toStringAsFixed(3)},${lng.toStringAsFixed(3)},$r';
    final hit = _cache[key];
    if (hit != null) return hit;

    // Web par Google Places API (New) — CORS supported
    if (kIsWeb) {
      return _googleNearby(lat, lng, r, key);
    }

    // Mobile par Overpass API
    return _overpassNearby(lat, lng, r, key);
  }

  // ─────────────────────────────────────────────
  // GOOGLE PLACES API (NEW) — Web ke liye
  // ─────────────────────────────────────────────
  static Future<MosqueResult> _googleNearby(double lat, double lng, int r, String key) async {
    const url = 'https://places.googleapis.com/v1/places:searchNearby';

    final body = jsonEncode({
      'includedTypes': ['mosque'],
      'maxResultCount': 20,
      'locationRestriction': {
        'circle': {
          'center': {'latitude': lat, 'longitude': lng},
          'radius': r.toDouble(),
        }
      }
    });

    try {
      final res = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': _googleApiKey,
          'X-Goog-FieldMask':
              'places.displayName,places.location,places.formattedAddress',
        },
        body: body,
      ).timeout(const Duration(seconds: 20));

      debugPrint('GOOGLE PLACES STATUS: ${res.statusCode}');

      if (res.statusCode != 200) {
        debugPrint('GOOGLE PLACES RESPONSE: ${res.body}'); // Error debug karne ke liye
        throw Exception('Google Places error: HTTP ${res.statusCode}');
      }

      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final places = (data['places'] as List?) ?? [];

      final out = <Mosque>[];
      for (final p in places) {
        final loc = (p['location'] as Map?) ?? {};
        final la = (loc['latitude'] as num?)?.toDouble();
        final lo = (loc['longitude'] as num?)?.toDouble();
        if (la == null || lo == null) continue;

        final name = (p['displayName']?['text'] ?? 'Mosque').toString();
        out.add(Mosque(
          name,
          la,
          lo,
          Geolocator.distanceBetween(lat, lng, la, lo),
        ));
      }

      out.sort((a, b) => a.distanceM.compareTo(b.distanceM));
      final result = MosqueResult(out, 'Google Places');
      if (out.isNotEmpty) _cache[key] = result;
      debugPrint('GOOGLE PLACES SUCCESS: ${out.length} mosques found');
      return result;
    } catch (e) {
      debugPrint('GOOGLE PLACES ERROR: $e');
      rethrow;
    }
  }

  // ─────────────────────────────────────────────
  // OVERPASS API — Android/iOS ke liye
  // ─────────────────────────────────────────────
  static String _query(double lat, double lng, int r) {
    final a = '(around:$r,$lat,$lng)';
    return '[out:json][timeout:25];('
        'nwr["amenity"="place_of_worship"]["religion"="muslim"]$a;'
        'nwr["amenity"="place_of_worship"]["religion"="islam"]$a;'
        'nwr["building"="mosque"]$a;'
        'nwr["building"="musalla"]$a;'
        'nwr["amenity"="place_of_worship"]["name"~"mosque|masjid",i]$a;'
        ');out center 200;';
  }

  static Future<MosqueResult> _overpassNearby(double lat, double lng, int r, String key) async {
    final errors = <String>[];
    for (final url in _overpassServers) {
      final host = Uri.parse(url).host;
      try {
        final res = await http
            .post(Uri.parse(url), body: {'data': _query(lat, lng, r)})
            .timeout(const Duration(seconds: 30));

        if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');

        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final elements = (data['elements'] as List?) ?? [];
        final remark = (data['remark'] ?? '').toString();

        if (elements.isEmpty && remark.toLowerCase().contains('error')) {
          throw Exception('server busy');
        }

        final out = <Mosque>[];
        for (final e in elements) {
          final tags = (e['tags'] as Map?) ?? {};
          final la = (e['lat'] ?? e['center']?['lat']) as num?;
          final lo = (e['lon'] ?? e['center']?['lon']) as num?;
          if (la == null || lo == null) continue;

          final name = (tags['name:en'] ?? tags['name'] ?? 'Mosque').toString();
          final dup = out.any((m) =>
              Geolocator.distanceBetween(m.lat, m.lng, la.toDouble(), lo.toDouble()) <
              (m.name == name ? 80 : 12));
          if (dup) continue;

          out.add(Mosque(
            name,
            la.toDouble(),
            lo.toDouble(),
            Geolocator.distanceBetween(lat, lng, la.toDouble(), lo.toDouble()),
          ));
        }

        out.sort((a, b) => a.distanceM.compareTo(b.distanceM));
        final result = MosqueResult(out, host);
        if (out.isNotEmpty) _cache[key] = result;
        debugPrint('OVERPASS SUCCESS: ${out.length} results from $host');
        return result;
      } catch (e) {
        var m = e.toString().replaceAll('Exception: ', '');
        if (m.length > 90) m = '${m.substring(0, 90)}…';
        errors.add('$host: $m');
        debugPrint('OVERPASS ERROR from $host: $m');
      }
    }
    throw Exception(errors.join('\n'));
  }
}