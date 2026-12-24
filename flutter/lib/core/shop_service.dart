import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../shared/models/shop.dart';
import 'api.dart';

class ShopService {
  /// Emits when the server says a shop changed (/shops/live, "ch" events).
  /// Reconnects with a growing delay; closes the connection when cancelled.
  static Stream<void> changes() {
    HttpClient? client;
    Timer? retry;
    var fails = 0;
    var stopped = false;
    late StreamController<void> out;
    Future<void> open() async {
      try {
        client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
        final req = await client!.getUrl(Uri.parse('${Api.base}/shops/live'));
        req.headers.set('Accept', 'text/event-stream');
        final res = await req.close();
        if (res.statusCode != 200) throw const HttpException('live unavailable');
        // after a reconnect something may have been missed
        if (fails > 0 && !stopped) out.add(null);
        fails = 0;
        await for (final line in res.transform(utf8.decoder).transform(const LineSplitter())) {
          if (stopped) return;
          if (line.replaceAll(' ', '') == 'event:ch') out.add(null);
        }
      } catch (_) {
        // retried below
      }
      client?.close(force: true);
      if (stopped) return;
      fails++;
      retry = Timer(Duration(seconds: fails > 10 ? 300 : 30 * fails), open);
    }

    out = StreamController<void>(
        onListen: open,
        onCancel: () {
          stopped = true;
          retry?.cancel();
          client?.close(force: true);
        });
    return out.stream;
  }

  static Future<List<Shop>> fetchShops() async {
    final json = await Api.getJson('/shops');
    final shops = json['shops'];
    if (shops is! Map) throw const FormatException('No shops in response');
    return [
      for (final e in shops.entries)
        if (e.value is Map)
          Shop('${e.key}', Map<String, dynamic>.from(e.value as Map)),
    ]..sort((a, b) => a.name.compareTo(b.name));
  }
}
