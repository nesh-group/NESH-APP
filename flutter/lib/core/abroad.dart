import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// Same order as neshIsAbroad() in index.html: GPS inside India wins,
/// then time zone and IP country (if they disagree, treat as India).
class Abroad {
  static final value = ValueNotifier<bool>(false);

  static Future<void> check() async {
    try {
      final p = await Geolocator.getLastKnownPosition();
      if (p != null && p.latitude >= 6 && p.latitude <= 37.5 && p.longitude >= 68 && p.longitude <= 97.5) {
        value.value = false;
        return;
      }
    } catch (_) {
      // no permission or no last position: use time zone and IP
    }
    final tz = DateTime.now().timeZoneOffset != const Duration(hours: 5, minutes: 30);
    value.value = tz;
    final ip = await _ipAbroad();
    if (ip != null) value.value = tz && ip;
  }

  static Future<bool?> _ipAbroad() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      return await () async {
        final res = await (await client.getUrl(Uri.parse('https://api.country.is/'))).close();
        final cc = jsonDecode(await res.transform(utf8.decoder).join())['country'];
        return cc is String ? cc != 'IN' : null;
      }()
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
