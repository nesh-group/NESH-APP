import '../../../core/lang.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/location.dart';
import '../../../shared/widgets/common.dart';

class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key});

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  final _map = MapController();
  late LatLng _pin = LatLng(Locations.current.value?.lat ?? 11.1458,
      Locations.current.value?.lng ?? 75.9648); // Kondotty
  late String _name = Locations.current.value?.name ?? 'Pinned location';
  List<Place> _results = [];
  var _busy = false;
  List<(String, LatLng)> _all = [], _near = [];

  @override
  void initState() {
    super.initState();
    _loadLandmarks();
  }

  // Named places from export.geojson, as index.html uses them
  Future<void> _loadLandmarks() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final res = await (await client.getUrl(Uri.parse('https://neshapp.in/export.geojson?v=1'))).close();
      final geo = jsonDecode(await res.transform(utf8.decoder).join()) as Map;
      final out = <(String, LatLng)>[];
      for (final f in geo['features'] as List) {
        final name = '${f['properties']?['name'] ?? ''}';
        var c = f['geometry']?['coordinates'];
        if (name.isEmpty || c is! List) continue;
        while (c is List && c.isNotEmpty && c.first is List && (c.first as List).first is List) {
          c = c.first;
        }
        final pts = c is List && c.first is num ? [c] : c as List;
        var lat = 0.0, lng = 0.0;
        for (final q in pts) {
          lng += (q[0] as num) / pts.length;
          lat += (q[1] as num) / pts.length;
        }
        out.add((name, LatLng(lat, lng)));
      }
      _all = out;
      if (mounted) _findNear();
    } catch (_) {
      // no landmarks: the pin still works
    } finally {
      client.close();
    }
  }

  // within 700 m of the pin, closest first
  void _findNear() {
    const d = Distance();
    final hits = [
      for (final l in _all)
        if (d(_pin, l.$2) <= 700) l
    ]..sort((a, b) => d(_pin, a.$2).compareTo(d(_pin, b.$2)));
    setState(() => _near = hits.take(8).toList());
  }

  Future<void> _confirm() async {
    try {
      final zones = await Locations.zones().first.timeout(const Duration(seconds: 8));
      if (zones.isNotEmpty && !zones.any((z) => z.contains(_pin.latitude, _pin.longitude))) {
        if (mounted) {
          await popup(context, 'Not available in your area',
              const T("Sorry, NESH isn't available at this location yet. Please pick a different location."));
        }
        return;
      }
    } catch (_) {
      // zones could not be read: don't block the person
    }
    await Locations.select(Place(_pin.latitude, _pin.longitude, _name));
    if (mounted) Navigator.pop(context);
  }

  void _move(LatLng p, String name) {
    setState(() {
      _pin = p;
      _name = name;
      _results = [];
    });
    _map.move(p, 16);
    _findNear();
  }

  Future<void> _gps() async {
    setState(() => _busy = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        await Geolocator.openLocationSettings();
        throw 'Turn on location and try again';
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw 'Location permission is needed';
      }
      final pos = await Geolocator.getCurrentPosition()
          .timeout(const Duration(seconds: 20));
      if (mounted) _move(LatLng(pos.latitude, pos.longitude), 'My location');
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) return;
    final client = HttpClient()..userAgent = 'NESH/1.3 (com.neshgroup.nesh)';
    try {
      final req = await client.getUrl(Uri.https('nominatim.openstreetmap.org',
          '/search', {'q': q, 'format': 'json', 'countrycodes': 'in', 'limit': '5'}));
      final res = await req.close().timeout(const Duration(seconds: 15));
      final list = jsonDecode(await res.transform(utf8.decoder).join()) as List;
      if (!mounted) return;
      setState(() => _results = [
            for (final r in list)
              Place(double.parse('${r['lat']}'), double.parse('${r['lon']}'),
                  '${r['display_name']}')
          ]);
      if (list.isEmpty) toast(context, 'No places found');
    } catch (_) {
      if (mounted) toast(context, 'Search failed');
    } finally {
      client.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _results.isNotEmpty ? _results : Locations.recent;
    return Scaffold(
      appBar: AppBar(title: const T('Delivery location')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            textInputAction: TextInputAction.search,
            onSubmitted: _search,
            decoration: const InputDecoration(
                hintText: 'Search area or place',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder()),
          ),
        ),
        if (list.isNotEmpty)
          SizedBox(
            height: 110,
            child: ListView(children: [
              for (final r in list)
                ListTile(
                  dense: true,
                  title: T(r.name,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => _move(LatLng(r.lat, r.lng), r.name),
                ),
            ]),
          ),
        Expanded(
          child: FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: _pin,
              initialZoom: 15,
              onTap: (_, p) {
                _pin = p;
                _name = 'Pinned location';
                _findNear();
              },
            ),
            children: [
              TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.neshgroup.nesh'),
              MarkerLayer(markers: [
                Marker(
                    point: _pin,
                    width: 44,
                    height: 44,
                    alignment: Alignment.topCenter,
                    child: const Icon(Icons.location_pin,
                        size: 44, color: Colors.red)),
              ]),
              const SimpleAttributionWidget(
                  source: Text('OpenStreetMap contributors')),
            ],
          ),
        ),
        if (_near.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: T('Tap the landmark nearest to your home \u{1F447}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
          SizedBox(
            height: 110,
            child: ListView(children: [
              for (final l in _near)
                ListTile(
                  dense: true,
                  title: Text(l.$1, maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => _move(l.$2, 'Near ${l.$1}'),
                ),
            ]),
          ),
        ],
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              TextButton.icon(
                  onPressed: _busy ? null : _gps,
                  icon: const Icon(Icons.my_location),
                  label: const T('Use my current location')),
              NeshButton('CONFIRM LOCATION', onPressed: _confirm),
            ]),
          ),
        ),
      ]),
    );
  }
}
