import 'dart:convert';
import 'dart:io';

/// Road distance in km, like roadKmShared() in index.html.
/// api.neshapp.in inside the home box, otherwise the public OSRM servers.
class Road {
  static final _cache = <String, double>{};
  static final _pending = <String>{};

  static bool _inBox(double lat, double lng) => lat >= 10.65 && lat <= 11.95 && lng >= 75.4 && lng <= 76.6;

  static String _key(double a, double b, double c, double d) =>
      [a, b, c, d].map((v) => v.toStringAsFixed(4)).join(',');

  /// Cached value, or null while it is fetched; [done] runs when it arrives.
  static double? km(double lat1, double lng1, double lat2, double lng2, void Function() done) {
    final k = _key(lat1, lng1, lat2, lng2);
    if (_cache.containsKey(k)) return _cache[k];
    if (_pending.add(k)) _fetch(k, lat1, lng1, lat2, lng2, done);
    return null;
  }

  static Future<void> _fetch(String k, double a, double b, double c, double d, void Function() done) async {
    final path = 'route/v1/driving/$b,$a;$d,$c?overview=false';
    final urls = [
      if (_inBox(a, b) && _inBox(c, d)) 'https://api.neshapp.in/route/car/$path',
      'https://router.project-osrm.org/$path',
      'https://routing.openstreetmap.de/routed-car/$path',
    ];
    for (final url in urls) {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
      try {
        final meters = await () async {
          final res = await (await client.getUrl(Uri.parse(url))).close();
          return jsonDecode(await res.transform(utf8.decoder).join())['routes'][0]['distance'] as num;
        }()
            .timeout(const Duration(seconds: 7));
        _cache[k] = meters / 1000;
        done();
        return;
      } catch (_) {
        // try the next server; a failed pair stays on the straight line estimate
      } finally {
        client.close(force: true);
      }
    }
  }
}
