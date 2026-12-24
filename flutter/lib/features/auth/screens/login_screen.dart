import '../../../core/referral.dart';
import '../../../core/lang.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/hero_art.dart';
import 'package:flutter/services.dart';
import '../../../app/theme.dart';
import '../../../core/session.dart';
import '../../../shared/widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

enum _Step { number, otp, register }

class _LoginScreenState extends State<LoginScreen> {
  final _number = TextEditingController();
  final _otp = TextEditingController();
  final _name = TextEditingController();
  final _refCode = TextEditingController();
  var _step = _Step.number;
  var _busy = false;
  String? _message;
  var _sends = 0;
  var _badCode = false;
  String? _verificationId;
  int? _resendToken;
  Timer? _timer;
  var _wait = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _number.dispose();
    _otp.dispose();
    _name.dispose();
    _refCode.dispose();
    super.dispose();
  }

  void _fail(Object e) {
    if (!mounted) return;
    final code = e is FirebaseAuthException ? e.code : '';
    setState(() {
      _busy = false;
      _badCode = code == 'invalid-verification-code';
      _message = _step == _Step.register
          ? "Couldn't create your account \u2014 check your connection and try again."
          : code == 'invalid-phone-number'
              ? 'Enter a valid 10-digit mobile number.'
              : code == 'too-many-requests'
                  ? 'Too many attempts. Please try again after some time.'
                  : code == 'quota-exceeded'
                      ? 'Too many code requests right now. Please try again later.'
                      : _step == _Step.otp
                          ? _otpFail(code)
                          : code == 'network-request-failed'
                              ? "Couldn't send the code \u2014 check your connection and try again."
                              : "Couldn't send the code. Please try again.";
      // index.html empties the boxes after a failed code, except on network errors
      if (_step == _Step.otp && code != 'network-request-failed') _otp.clear();
    });
  }

  // same messages as otpFailMsg() in index.html
  String _otpFail(String code) {
    if (code == 'network-request-failed') return 'Check your connection and try again.';
    if (code == 'session-expired' || code == 'code-expired') return 'Code expired. Tap Resend code.';
    final ref = code.isEmpty ? '' : ' (ref: $code)';
    if (code == 'invalid-verification-code') return 'Wrong code. Please check and try again.$ref';
    return "Couldn't verify the code. Tap Resend code and try again.$ref";
  }

  Widget _errorText() => _message == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 14),
          child: T(_message!, style: const TextStyle(fontSize: 13, color: NeshColors.chili)),
        );

  Future<void> _sendOtp() async {
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(_number.text)) {
      return setState(() => _message = 'Enter a valid 10-digit mobile number.');
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: '+91${_number.text}',
        forceResendingToken: _resendToken,
        verificationCompleted: (c) => _signIn(c),
        verificationFailed: _fail,
        codeSent: (id, token) {
          if (!mounted) return;
          _verificationId = id;
          _resendToken = token;
          _timer?.cancel();
          _wait = 120;
          _sends++;
          _timer = Timer.periodic(const Duration(seconds: 1), (t) {
            setState(() => _wait--);
            if (_wait <= 0) t.cancel();
          });
          setState(() {
            _busy = false;
            _step = _Step.otp;
          });
        },
        codeAutoRetrievalTimeout: (id) => _verificationId = id,
      );
    } catch (e) {
      _fail(e);
    }
  }

  Future<void> _signIn(PhoneAuthCredential credential) async {
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.signInWithCredential(credential);
      final exists = await Session.loginIfExists(_number.text);
      if (!mounted) return;
      if (exists) return Navigator.pop(context);
      setState(() {
        _busy = false;
        _step = _Step.register;
      });
    } catch (e) {
      _fail(e);
    }
  }

  Future<void> _register() async {
    final name = _name.text.trim();
    if (name.isEmpty) return toast(context, 'Enter your name');
    setState(() => _busy = true);
    try {
      await Session.register(_number.text, name);
      if (_refCode.text.trim().isNotEmpty) {
        final msg = await Referral.apply(_number.text, _refCode.text);
        if (mounted) toast(context, msg);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _fail(e);
    }
  }

  Widget _field(TextEditingController c, String hint, {int? max, bool phone = false, bool digits = true, bool locked = false}) => TextField(
        controller: c,
        readOnly: locked,
        maxLength: max,
        keyboardType: digits ? TextInputType.number : TextInputType.name,
        textAlign: max == 6 ? TextAlign.center : TextAlign.start,
        style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: max == 6 ? 14 : 0),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: tr(hint),
          counterText: '',
          prefixText: phone ? '+91  ' : null,
          filled: true,
          fillColor: NeshColors.fieldBg,
          enabledBorder: _border(const Color(0xFFF0DFA0)),
          focusedBorder: _border(NeshColors.marigold),
        ),
      );

  // six boxes drawn over one invisible input, so paste and autofill still work
  Widget _codeBoxes() => Stack(children: [
        Row(children: [
          for (var i = 0; i < 6; i++) ...[
            if (i > 0) const SizedBox(width: 9),
            Expanded(
              child: AspectRatio(
                aspectRatio: 1 / 1.12,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _badCode ? const Color(0xFFFDECEA) : NeshColors.fieldBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        width: 2,
                        color: _badCode
                            ? const Color(0xFFD93025)
                            : i == _otp.text.length
                            ? NeshColors.marigold
                            : i < _otp.text.length ? const Color(0xFFE0A800) : const Color(0xFFF0DFA0)),
                  ),
                  child: T(i < _otp.text.length ? _otp.text[i] : '',
                      style: GoogleFonts.poppins(fontSize: 26, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          ],
        ]),
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            child: TextField(
              controller: _otp,
              autofocus: true,
              expands: true,
              maxLines: null,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              onChanged: (_) => setState(() => _badCode = false),
            ),
          ),
        ),
      ]);

  OutlineInputBorder _border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: 2));

  Widget _button(String label, bool ready, VoidCallback onTap) => FilledButton(
        onPressed: ready && !_busy ? onTap : null,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          disabledBackgroundColor: const Color(0xFFF3EBCB),
          disabledForegroundColor: const Color(0xFFA8996A),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: T(_busy ? 'Please wait...' : label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
      );

  Widget _registerView() => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
            Align(
                alignment: Alignment.centerLeft,
                child: BackButton(color: NeshColors.chili, onPressed: () => setState(() => _step = _Step.number))),
            const SizedBox(height: 40),
            const T('NEW ORDER TICKET', style: TextStyle(fontSize: 12, letterSpacing: 1.5, fontWeight: FontWeight.w700, color: NeshColors.chili)),
            T("What's your name?", style: GoogleFonts.fraunces(fontSize: 30, fontWeight: FontWeight.w700)),
            const SizedBox(height: 24),
            T('Mobile: +91 ${_number.text}'),
            const SizedBox(height: 14),
            _field(_name, 'Full name', digits: false),
            const SizedBox(height: 14),
            _field(_refCode, "Friend's code (optional)", digits: false),
            const SizedBox(height: 14),
            _errorText(),
            const SizedBox(height: 14),
            _button('Continue', _name.text.trim().isNotEmpty, _register),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => _step == _Step.register ? _registerView() : Scaffold(
        backgroundColor: NeshColors.header,
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            const Align(alignment: Alignment.centerLeft, child: BackButton(color: NeshColors.chili)),
            T('NESH', style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 9)),
            const HeroArt(),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                    color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
                child: ListView(padding: const EdgeInsets.fromLTRB(22, 26, 22, 28), children: [
                  T('Login or Sign up', style: GoogleFonts.poppins(fontSize: 26, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  const T('Enter your mobile number to continue with your order.'),
                  const SizedBox(height: 14),
                  if (_step != _Step.register)
                    _field(_number, 'Mobile number', max: 10, phone: true, locked: _step == _Step.otp),
                  _errorText(),
                  if (_step == _Step.number) ...[
                    const SizedBox(height: 14),
                    _button('Continue', _number.text.length == 10, _sendOtp),
                  ],
                  if (_step == _Step.otp) ...[
                    const SizedBox(height: 14),
                    const T('Enter the 6-digit code we sent you.'),
                    const SizedBox(height: 14),
                    _codeBoxes(),
                    const SizedBox(height: 14),
                    _button('Verify & continue', _otp.text.length == 6, () => _signIn(PhoneAuthProvider.credential(
                        verificationId: _verificationId!, smsCode: _otp.text))),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      TextButton(
                        onPressed: _wait > 0 || _busy || _sends >= 3 ? null : _sendOtp,
                        child: T(_wait > 0
                            ? 'Resend in ${_wait ~/ 60}:${(_wait % 60).toString().padLeft(2, '0')}'
                            : _sends >= 3 ? 'Limit reached' : 'Resend code'),
                      ),
                      TextButton(
                        onPressed: () => setState(() {
                          _step = _Step.number;
                          _resendToken = null;
                          _message = null;
                          _badCode = false;
                          _otp.clear();
                        }),
                        child: const T('Change number'),
                      ),
                    ]),
                  ],
                ]),
              ),
            ),
          ]),
        ),
      );
}
