import 'dart:math' as math;
import 'package:adhan/adhan.dart' show Coordinates;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/mosque_service.dart';
import '../state/app_state.dart';
import '../theme.dart';

String _dist(double m) =>
    m < 1000 ? '${m.round()} m' : '${(m / 1000).toStringAsFixed(1)} km';

Future<void> _open(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

class MosqueScreen extends StatefulWidget {
  const MosqueScreen({super.key});
  @override
  State<MosqueScreen> createState() => _MosqueScreenState();
}

class _MosqueScreenState extends State<MosqueScreen> {
  final _map = MapController();
  double _km = 3;
  bool _loading = false;
  String? _error;
  String _server = '';
  List<Mosque> _mosques = [];
  int? _selected;
  Coordinates? _for;

  double _zoom(double km) => 14.6 - math.log(km) / math.ln2;

  void _move(LatLng p, double zoom) {
    try {
      _map.move(p, zoom);
    } catch (_) {}
  }

  Future<void> _search(Coordinates c) async {
    setState(() {
      _loading = true;
      _error = null;
      _selected = null;
    });
    try {
      final res = await MosqueService.nearby(c.latitude, c.longitude, _km * 1000);
      if (!mounted) return;
      setState(() {
        _mosques = res.mosques;
        _server = res.server;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _mosques = [];
        _error = 'Could not load mosque data.\n'
            '${e.toString().replaceAll('Exception: ', '')}';
      });
    }
    if (!mounted) return;
    setState(() => _loading = false);
    _move(LatLng(c.latitude, c.longitude), _zoom(_km));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppState>().coords;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    if (c == null) return const Center(child: CircularProgressIndicator());

    if (_for == null ||
        _for!.latitude != c.latitude ||
        _for!.longitude != c.longitude) {
      _for = c;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _search(c);
      });
    }

    final me = LatLng(c.latitude, c.longitude);
    final gmapsSearch =
        'https://www.google.com/maps/search/mosque/@${c.latitude},${c.longitude},15z';

    return Column(children: [
      // radius control
      Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
        decoration: cardDecoration(context),
        child: Row(children: [
          const Icon(Icons.radar, color: AppColors.primary),
          const SizedBox(width: 8),
          Text('Radius', style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.white : AppColors.ink)),
          Expanded(
            child: Slider(
              value: _km,
              min: 1,
              max: 10,
              divisions: 9,
              label: '${_km.round()} km',
              onChanged: (v) => setState(() => _km = v),
              onChangeEnd: (_) => _search(c),
            ),
          ),
          Text('${_km.round()} km',
              style: TextStyle(fontWeight: FontWeight.w700, color: isDark ? Colors.white : AppColors.ink)),
        ]),
      ),
      // map
      Expanded(
        flex: 5,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(children: [
              FlutterMap(
                mapController: _map,
                options: MapOptions(initialCenter: me, initialZoom: _zoom(_km)),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.prayer_app',
                  ),
                  CircleLayer(circles: [
                    CircleMarker(
                      point: me,
                      radius: _km * 1000,
                      useRadiusInMeter: true,
                      color: AppColors.primary.withAlpha(25),
                      borderColor: AppColors.primary.withAlpha(140),
                      borderStrokeWidth: 2,
                    ),
                  ]),
                  MarkerLayer(markers: [
                    Marker(
                      point: me,
                      width: 22,
                      height: 22,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A73E8),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 4)
                          ],
                        ),
                      ),
                    ),
                    for (var i = 0; i < _mosques.length; i++)
                      Marker(
                        point: LatLng(_mosques[i].lat, _mosques[i].lng),
                        width: 40,
                        height: 40,
                        alignment: Alignment.topCenter,
                        child: GestureDetector(
                          onTap: () => setState(() => _selected = i),
                          child: Icon(Icons.location_on,
                              size: _selected == i ? 46 : 38,
                              color: _selected == i
                                  ? AppColors.gold
                                  : AppColors.primary),
                        ),
                      ),
                  ]),
                  const SimpleAttributionWidget(
                      source: Text('OpenStreetMap contributors')),
                ],
              ),
              if (_loading)
                Positioned.fill(
                  child: Container(
                    color: isDark ? Colors.black54 : Colors.white54,
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                ),
            ]),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 12, 0),
        child: Row(children: [
          Expanded(
            child: Text(
              _loading ? 'Searching…' : '${_mosques.length} mosques nearby',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: isDark ? Colors.white : AppColors.ink),
            ),
          ),
          TextButton.icon(
            onPressed: () => _open(gmapsSearch),
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('Google Maps'),
          ),
          IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Search again',
              icon: const Icon(Icons.refresh),
              onPressed: () => _search(c)),
        ]),
      ),
      if (!_loading && _error == null && _server.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('Data: OpenStreetMap ($_server)',
                style: TextStyle(color: isDark ? Colors.white54 : AppColors.muted, fontSize: 11.5)),
          ),
        ),
      // list
      Expanded(
        flex: 4,
        child: _error != null
            ? _Message(text: _error!, onGoogle: () => _open(gmapsSearch))
            : (!_loading && _mosques.isEmpty)
                ? _Message(
                    text: 'No mosques found in this radius.\n'
                        'OpenStreetMap data may be incomplete in your area. '
                        'Try a bigger radius or search on Google Maps.',
                    onGoogle: () => _open(gmapsSearch))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: _mosques.length,
                    itemBuilder: (_, i) {
                      final m = _mosques[i];
                      final sel = _selected == i;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _selected = i);
                          _move(LatLng(m.lat, m.lng), 16);
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                          decoration: cardDecoration(context, border: sel ? AppColors.gold : null),
                          child: Row(children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                  color: AppColors.primary.withAlpha(28),
                                  shape: BoxShape.circle),
                              child: const Icon(Icons.mosque_outlined,
                                  color: AppColors.primary, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(m.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? Colors.white : AppColors.ink)),
                            ),
                            Text(_dist(m.distanceM),
                                style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700)),
                            IconButton(
                              tooltip: 'Directions in Google Maps',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.directions,
                                  color: AppColors.primary),
                              onPressed: () => _open(
                                  'https://www.google.com/maps/dir/?api=1&destination=${m.lat},${m.lng}'),
                            ),
                          ]),
                        ),
                      );
                    },
                  ),
      ),
    ]);
  }
}

class _Message extends StatelessWidget {
  final String text;
  final VoidCallback onGoogle;
  const _Message({required this.text, required this.onGoogle});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(color: isDark ? Colors.white70 : AppColors.muted)),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onGoogle,
            icon: const Icon(Icons.map_outlined),
            label: const Text('Search mosques on Google Maps'),
          ),
        ]),
      ),
    );
  }
}