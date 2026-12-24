import '../shared/models/user.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Session {
  /// Logged in customer's name; null when logged out.
  static final name = ValueNotifier<String?>(null);

  static Future<void> refresh() async {
    try {
      final n = await number();
      name.value = n == null ? null : (await Profile.load(n)).name;
    } catch (_) {}
  }

  static DatabaseReference _customer(String n) =>
      FirebaseDatabase.instance.ref('customers/$n');

  static Future<String?> number() async =>
      (await SharedPreferences.getInstance()).getString('number');

  static Future<void> _save(String n) async =>
      (await SharedPreferences.getInstance()).setString('number', n);

  /// True if the customer already exists (and is now logged in).
  static Future<bool> loginIfExists(String n) async {
    final snap = await _customer(n).get().timeout(const Duration(seconds: 15));
    if (snap.exists) {
      await _save(n);
      await refresh();
    }
    return snap.exists;
  }

  static Future<void> register(String n, String name) async {
    await _customer(n).set({
      'name': name,
      'number': n,
      'orderIndexReady': true,
    }).timeout(const Duration(seconds: 15));
    await _save(n);
    Session.name.value = name;
  }

  static Future<void> logout() async {
    await (await SharedPreferences.getInstance()).remove('number');
    await FirebaseAuth.instance.signOut();
    Session.name.value = null;
  }
}

class Profile {
  static DatabaseReference _ref(String n) =>
      FirebaseDatabase.instance.ref('customers/$n');

  static Future<NeshUser> load(String n) async {
    final snap = await _ref(n).get().timeout(const Duration(seconds: 15));
    final v = snap.value is Map ? snap.value as Map : const {};
    return NeshUser(n, v);
  }

  static Future<void> save(String n, String name, String email) async {
    await _ref(n)
      .update({'name': name, 'email': email.isEmpty ? null : email})
      .timeout(const Duration(seconds: 10));
    Session.name.value = name;
  }

  /// False if the data is gone but the login needs a fresh sign-in to remove.
  static Future<bool> delete(String n) async {
    await _ref(n).remove().timeout(const Duration(seconds: 10));
    var authGone = false;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await user.delete();
        authGone = true;
      }
    } catch (_) {}
    await Session.logout();
    return authGone;
  }
}
