import '../../../core/lang.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app/theme.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/session.dart';
import '../../../shared/widgets/common.dart';
import 'edit_profile_screen.dart';
import '../widgets/account_dropdown.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  String? _number;
  String? _error;
  var _loaded = false;
  var _busy = false;
  var _hasUpdate = false; // html.has-update in index.html
  static const _build = 20; // pubspec version 1.3.0+20
  static const _store = 'https://play.google.com/store/apps/details?id=com.neshgroup.nesh';

  @override
  void initState() {
    super.initState();
    _load();
    _checkUpdate();
  }

  Future<void> _checkUpdate() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final url = 'https://neshapp.in/version.json?t=${DateTime.now().millisecondsSinceEpoch}';
      final res = await (await client.getUrl(Uri.parse(url))).close();
      final v = jsonDecode(await res.transform(utf8.decoder).join());
      final latest = int.tryParse('${v['latestBuild']}') ?? 0;
      if (mounted && latest > _build) setState(() => _hasUpdate = true);
    } catch (_) {
      // index.html ignores a failed check too
    } finally {
      client.close();
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final n = await Session.number();
      if (n != null) {
        final p = await Profile.load(n);
        _name.text = p.name;
        _email.text = p.email;
      }
      _number = n;
      _error = null;
      _loaded = true;
    } catch (e) {
      _error = 'Could not load your account';
    }
    if (mounted) setState(() {});
  }

  Future<void> _run(Future<void> Function() action, String done,
      {bool close = false}) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      toast(context, done);
      if (close) return Navigator.pop(context);
    } catch (e) {
      if (mounted) toast(context, 'Failed. Check your connection.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete() => deleteAccount(context, _number!,
      onBusy: (b) => setState(() => _busy = b), onDone: () => Navigator.pop(context));

  Widget _row(String label, VoidCallback? onTap,
          {IconData? icon, Color text = NeshColors.ink, Color bg = NeshColors.fieldBg, Color line = NeshColors.fieldBorder, bool chev = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(chev ? 12 : 10),
              side: BorderSide(color: line, width: 1.5)),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: chev ? 14 : 10, vertical: chev ? 14 : 10),
              child: Row(children: [
                if (icon != null) ...[Icon(icon, size: 16, color: text), const SizedBox(width: 8)],
                Expanded(child: T(label, style: TextStyle(fontSize: chev ? 15 : 13, fontWeight: FontWeight.w700, color: text))),
                if (chev) const T('\u203A', style: TextStyle(fontSize: 22, height: 1, color: NeshColors.chili)),
              ]),
            ),
          ),
        ),
      );

  static const _sub = TextStyle(fontSize: 13, color: Color(0xFF6B5E3D));

  Widget _profileCard() => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: NeshColors.fieldBg,
            border: Border.all(color: NeshColors.fieldBorder, width: 1.5),
            borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          CircleAvatar(
              radius: 26,
              backgroundColor: NeshColors.chili,
              child: T(_name.text.isEmpty ? '?' : _name.text[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800))),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              T(_name.text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: NeshColors.ink)),
              T('+91 $_number', style: _sub),
              if (_email.text.isNotEmpty) T(_email.text, style: _sub),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: !_loaded
              ? (_error == null
                  ? const Center(child: CircularProgressIndicator())
                  : EmptyView(_error!, onRetry: _load))
              : ListView(padding: const EdgeInsets.fromLTRB(24, 32, 24, 24), children: [
                  const Align(alignment: Alignment.centerLeft, child: BackButton(color: NeshColors.chili)),
                  const SizedBox(height: 40),
                  const T('SETTINGS', style: TextStyle(fontSize: 12, letterSpacing: 1.5, fontWeight: FontWeight.w700, color: NeshColors.chili)),
                  T('Account', style: GoogleFonts.fraunces(fontSize: 30, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 24),
                  if (_number == null) ...[
                    const T('Login to manage your account'),
                    const SizedBox(height: 14),
                  ] else ...[
                    _profileCard(),
                    _row('Edit profile', () async {
                      await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => EditProfileScreen(number: _number!, name: _name.text, email: _email.text)));
                      _load();
                    }, chev: true),
                  ],
                  // Call Support shows only when app_config/supportPhone has a number
                  StreamBuilder<DatabaseEvent>(
                    stream: FirebaseDatabase.instance.ref('app_config/supportPhone/number').onValue,
                    builder: (_, snap) {
                      final phone = '${snap.data?.snapshot.value ?? ''}';
                      return phone.isEmpty
                          ? const SizedBox.shrink()
                          : _row('Call Support', () => launchUrl(Uri.parse('tel:$phone')));
                    },
                  ),
                  _row('Privacy Policy', () => launchUrl(Uri.parse('https://neshapp.in/privacy.html'), mode: LaunchMode.externalApplication)),
                  if (_hasUpdate) ...[
                    _row('Rate NESH on Play Store', () => launchUrl(Uri.parse(_store), mode: LaunchMode.externalApplication)),
                    _row('Update available \u2014 tap to update', () => launchUrl(Uri.parse(_store), mode: LaunchMode.externalApplication)),
                  ],
                  if (_number == null)
                    _row('Login', () async {
                      await Navigator.pushNamed(context, '/login');
                      _load();
                    }, text: NeshColors.chili)
                  else ...[
                    _row('Logout', () async {
                      await Session.logout();
                      if (context.mounted) Navigator.pop(context);
                    }, text: NeshColors.chili),
                    _row('Delete Account', _busy ? null : _delete,
                        text: const Color(0xFFC0392B), bg: const Color(0xFFFDF0EE), line: const Color(0xFFF3C6C0)),
                  ],
                ]),
        ),
      );
}
