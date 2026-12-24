import 'dart:convert';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Place {
  final double lat, lng;
  final String name;
  const Place(this.lat, this.lng, this.name);
  Map<String, dynamic> toJson() => {'lat': lat, 'lng': lng, 'name': name};
  static Place from(Map j) => Place(
      (j['lat'] as num).toDouble(), (j['lng'] as num).toDouble(), '${j['name']}');
}

class Zone {
  final String id;
  final List<Map> bounds;
  final Set<String> shopIds;
  Zone(this.id, this.bounds, this.shopIds);

  bool contains(double lat, double lng) {
    var inside = false;
    for (var i = 0, j = bounds.length - 1; i < bounds.length; j = i++) {
      final yi = bounds[i]['lat'] as num, xi = bounds[i]['lng'] as num;
      final yj = bounds[j]['lat'] as num, xj = bounds[j]['lng'] as num;
      if ((yi > lat) != (yj > lat) &&
          lng < (xj - xi) * (lat - yi) / (yj - yi) + xi) {
        inside = !inside;
      }
    }
    return inside;
  }
}

class Locations {
  static final current = ValueNotifier<Place?>(null);
  static List<Place> recent = [];

  static Future<void> restore() async {
    final p = await SharedPreferences.getInstance();
    try {
      recent = [
        for (final s in p.getStringList('places') ?? <String>[])
          Place.from(jsonDecode(s) as Map)
      ];
    } catch (_) {
      recent = [];
    }
    if (recent.isNotEmpty) current.value = recent.first;
  }

  static Future<void> select(Place place) async {
    recent = [
      place,
      ...recent.where((r) => r.lat != place.lat || r.lng != place.lng)
    ].take(5).toList();
    current.value = place;
    final p = await SharedPreferences.getInstance();
    await p.setStringList(
        'places', [for (final r in recent) jsonEncode(r.toJson())]);
  }

  static Stream<List<Zone>> zones() => FirebaseDatabase.instance
          .ref('app_config/shopZones')
          .onValue
          .map((event) {
        final v = event.snapshot.value;
        if (v is! Map) return <Zone>[];
        final out = <Zone>[];
        v.forEach((id, z) {
          if (z is! Map) return;
          final b = z['bounds'];
          final points = (b is Map ? b.values : (b is List ? b : const []))
              .whereType<Map>()
              .where((q) => q['lat'] is num && q['lng'] is num)
              .toList();
          final ids = z['shopIds'];
          if (points.length >= 3) {
            out.add(Zone('$id', points, {
              if (ids is Map)
                for (final e in ids.entries)
                  if (e.value != null && e.value != false) '${e.key}',
            }));
          }
        });
        return out;
      });
}
