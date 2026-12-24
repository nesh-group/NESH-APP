import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Local draft only: no order is submitted to the live database.
class Cart {
  static final lines = ValueNotifier<List<Map<String, dynamic>>>([]);
  static Future<void>? _loading;
  static Future<void> load() => _loading ??= _read();
  static Future<void> _read() async {
    final p = await SharedPreferences.getInstance();
    try {
      final data = jsonDecode(p.getString('cart_draft_v1') ?? '[]') as List;
      lines.value = data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) { lines.value = []; }
  }
  static Future<void> change(Map<String, dynamic> line, int delta) async {
    await load();
    final next = lines.value.map((e) => Map<String, dynamic>.from(e)).toList();
    final i = next.indexWhere((e) => e['shopId'] == line['shopId'] && e['id'] == line['id']);
    if (i < 0 && delta > 0) next.add({...line, 'qty': delta});
    if (i >= 0) {
      final q = (next[i]['qty'] as num? ?? 0).toInt() + delta;
      if (q <= 0) { next.removeAt(i); } else { next[i]['qty'] = q; }
    }
    lines.value = next;
    await (await SharedPreferences.getInstance()).setString('cart_draft_v1', jsonEncode(next));
  }
  static int count(List<Map<String, dynamic>> list) => list.fold(0, (a,b) => a + (b['qty'] as num? ?? 0).toInt());
  static double total(List<Map<String, dynamic>> list) => list.fold(0.0, (a,b) => a + (b['qty'] as num? ?? 0) * (b['price'] as num? ?? 0));
}
