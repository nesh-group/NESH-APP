import '../../../core/lang.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app/theme.dart';
import '../../../core/session.dart';
import '../../../shared/widgets/common.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.number, required this.name, required this.email});
  final String number, name, email;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final _name = TextEditingController(text: widget.name);
  late final _email = TextEditingController(text: widget.email);
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim(), email = _email.text.trim();
    if (name.isEmpty) return setState(() => _error = 'Please enter your name.');
    if (email.isNotEmpty && !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return setState(() => _error = 'Please enter a valid email address.');
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Profile.save(widget.number, name, email);
      if (!mounted) return;
      await popup(context, 'Profile updated', const T('Your details have been saved.'));
      if (!mounted) return;
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = "Couldn't save \u2014 check your connection and try again.";
        });
      }
    }
  }

  List<Widget> _field(String label, TextEditingController c, String hint, int max, TextInputType type) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: color, width: 1.5));
    return [
      T(label,
          style: const TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .48, color: Color(0xFF6B5E3D))),
      const SizedBox(height: 14),
      TextField(
        controller: c,
        maxLength: max,
        keyboardType: type,
        decoration: InputDecoration(
            hintText: tr(hint),
            counterText: '',
            filled: true,
            fillColor: NeshColors.fieldBg,
            enabledBorder: border(NeshColors.fieldBorder),
            focusedBorder: border(NeshColors.marigold)),
      ),
      const SizedBox(height: 14),
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 32, 24, 24), children: [
            const Align(alignment: Alignment.centerLeft, child: BackButton(color: NeshColors.chili)),
            const SizedBox(height: 40),
            const T('MY ACCOUNT', style: TextStyle(fontSize: 12, letterSpacing: 1.5, fontWeight: FontWeight.w700, color: NeshColors.chili)),
            const SizedBox(height: 4),
            T('Edit profile', style: GoogleFonts.fraunces(fontSize: 30, fontWeight: FontWeight.w700, color: NeshColors.ink)),
            const SizedBox(height: 24),
            ..._field('Name', _name, 'Full name', 60, TextInputType.name),
            ..._field('Email (optional)', _email, 'you@example.com', 100, TextInputType.emailAddress),
            if (_error != null) ...[
              T(_error!, style: const TextStyle(fontSize: 13, color: NeshColors.chili)),
              const SizedBox(height: 14),
            ],
            NeshButton('Save', busy: _busy, onPressed: _save),
          ]),
        ),
      );
}
