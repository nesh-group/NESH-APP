import '../../../core/lang.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import 'dart:io';
import '../../../app/theme.dart';
import '../../../core/session.dart';
import '../../../shared/widgets/common.dart';
import '../screens/settings_screen.dart';

Future<void> deleteAccount(BuildContext context, String number,
    {void Function(bool)? onBusy, VoidCallback? onDone}) async {
  final yes = await confirm(context, '\u26A0\uFE0F Delete account',
      "This permanently deletes your account and saved details (name, number, address). This can't be undone. Are you sure?",
      ok: 'Delete', cancel: 'Cancel');
  if (!yes || !context.mounted) return;
  onBusy?.call(true);
  try {
    final authGone = await Profile.delete(number);
    if (!context.mounted) return;
    await popup(
        context,
        authGone ? 'Account deleted' : 'One more step',
        T(authGone
            ? 'Your account and saved details have been deleted.'
            : 'Your saved details are deleted. To remove your login too, please log in again and tap Delete Account once more.'));
    if (context.mounted) onDone?.call();
  } catch (_) {
    if (!context.mounted) return;
    onBusy?.call(false);
    await popup(context, 'Oops', const T("Couldn't delete your account \u2014 check your connection and try again."));
  }
}

const _store = 'https://play.google.com/store/apps/details?id=com.neshgroup.nesh';

Future<bool> _hasUpdate() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final url = 'https://neshapp.in/version.json?t=${DateTime.now().millisecondsSinceEpoch}';
    final res = await (await client.getUrl(Uri.parse(url))).close();
    final v = jsonDecode(await res.transform(utf8.decoder).join());
    return (int.tryParse('${v['latestBuild']}') ?? 0) > 20; // pubspec 1.3.0+20
  } catch (_) {
    return false;
  } finally {
    client.close();
  }
}

void _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

// #cat-account-dropdown from index.html
Future<void> showAccountDropdown(BuildContext context) async {
  final number = await Session.number();
  if (!context.mounted) return;
  final update = _hasUpdate();
  final picked = await showGeneralDialog<VoidCallback>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    pageBuilder: (c, _, __) {
      Widget item(String icon, String label, VoidCallback action,
              {Color text = NeshColors.ink, Color bg = NeshColors.fieldBg, Color line = NeshColors.fieldBorder, double top = 8}) =>
          GestureDetector(
            onTap: () => Navigator.pop(c, action),
            child: Container(
              margin: EdgeInsets.only(top: top),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: bg, border: Border.all(color: line, width: 1.5), borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                SvgPicture.string(icon, width: 15, height: 15),
                const SizedBox(width: 8),
                Flexible(child: T(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: text))),
              ]),
            ),
          );
      return SafeArea(
        child: Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.only(top: 58, right: 16, bottom: 16),
            child: Material(
              color: Colors.white,
              elevation: 10,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16), side: const BorderSide(color: NeshColors.fieldBorder)),
              child: SizedBox(
                width: 240,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    item('<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#2B7A78" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06A1.65 1.65 0 0 0 4.6 15a1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06A1.65 1.65 0 0 0 9 4.6a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06A1.65 1.65 0 0 0 19.4 9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>', 'Settings',
                        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())), top: 0),
                    StreamBuilder<DatabaseEvent>(
                      stream: FirebaseDatabase.instance.ref('app_config/supportPhone/number').onValue,
                      builder: (_, snap) {
                        final phone = '${snap.data?.snapshot.value ?? ''}';
                        return phone.isEmpty
                            ? const SizedBox.shrink()
                            : item('<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#2B7A78" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6 19.79 19.79 0 0 1-3.07-8.67A2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72c.127.96.362 1.903.7 2.81a2 2 0 0 1-.45 2.11L8.09 9.91a16 16 0 0 0 6 6l1.27-1.27a2 2 0 0 1 2.11-.45c.907.338 1.85.573 2.81.7A2 2 0 0 1 22 16.92z"/></svg>', 'Call Support', () => launchUrl(Uri.parse('tel:$phone')));
                      },
                    ),
                    item('<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#2B7A78" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/></svg>', 'Privacy Policy', () => _open('https://neshapp.in/privacy.html')),
                    FutureBuilder<bool>(
                      future: update,
                      builder: (_, snap) => snap.data != true
                          ? const SizedBox.shrink()
                          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              item('<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#2B7A78" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2"/></svg>', 'Rate NESH on Play Store', () => _open(_store)),
                              item('<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#2B7A78" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="23 4 23 10 17 10"/><path d="M20.49 15a9 9 0 1 1-2.12-9.36L23 10"/></svg>', 'Update available \u2014 tap to update', () => _open(_store)),
                            ]),
                    ),
                    if (number == null)
                      item('<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#C97F00" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M15 3h4a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2h-4"/><polyline points="10 17 15 12 10 7"/><line x1="15" y1="12" x2="3" y2="12"/></svg>', 'Login', () => Navigator.pushNamed(context, '/login'), text: NeshColors.chili)
                    else ...[
                      item('<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#C97F00" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><polyline points="16 17 21 12 16 7"/><line x1="21" y1="12" x2="9" y2="12"/></svg>', 'Logout', () => Session.logout(), text: NeshColors.chili),
                      item('<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#C0392B" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="3 6 5 6 21 6"/><path d="M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6"/><path d="M10 11v6"/><path d="M14 11v6"/><path d="M9 6V4a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2"/></svg>', 'Delete Account', () => deleteAccount(context, number),
                          text: const Color(0xFFC0392B), bg: const Color(0xFFFDF0EE), line: const Color(0xFFF3C6C0)),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  if (context.mounted) picked?.call();
}
