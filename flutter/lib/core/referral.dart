import 'package:firebase_database/firebase_database.dart';

/// Friend's code, same checks and writes as referralApplyCode() in index.html.
class Referral {
  static DatabaseReference _ref(String p) => FirebaseDatabase.instance.ref(p);

  static Future<DataSnapshot> _get(String p) => _ref(p).get().timeout(const Duration(seconds: 15));

  /// app_config/referral: on unless switched off, and value above 0.
  static Future<bool> isOn() async {
    final c = (await _get('app_config/referral')).value;
    return c is Map && c['on'] != false && (num.tryParse('${c['value']}') ?? 0) > 0;
  }

  /// Returns the message to show.
  static Future<String> apply(String phone, String raw) async {
    try {
      final code = raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
      if (!await isOn()) return 'Refer & Earn is not available right now.';
      if ((await _get('referral/$phone/by')).exists) return 'You have already used a friend\u2019s code.';
      if (code.length < 4) return 'Enter your friend\u2019s code.';
      final owner = await _get('referralCodes/$code');
      final friend = owner.exists ? '${owner.value}' : '';
      if (friend.isEmpty) return 'This code is not valid.';
      if (friend == phone) return 'You cannot use your own code.';
      if ((await _get('customers/$phone/orderIndex')).exists) {
        return 'A friend\u2019s code works only before your first order.';
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      await _ref('referral/$phone').update({'by': friend, 'byAt': now});
      await _ref('referralFriends/$friend/$phone/j').set(now);
      return '\u2705 Code applied! Your friend will get their reward once your first order is delivered.';
    } catch (_) {
      return 'Could not check the code. Check your internet and try again.';
    }
  }
}
