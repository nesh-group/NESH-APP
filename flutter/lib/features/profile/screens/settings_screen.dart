import '../../../core/lang.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  BoxDecoration _box(double r) => BoxDecoration(
      color: NeshColors.fieldBg,
      border: Border.all(color: NeshColors.fieldBorder, width: 1.5),
      borderRadius: BorderRadius.circular(r));

  static const _bold = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: NeshColors.ink);

  Widget _group(BuildContext context, String label, List<String> options, {int on = 0, ValueChanged<int>? pick}) => Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(14),
        decoration: _box(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          T(label,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .48, color: Color(0xFF6B5E3D))),
          const SizedBox(height: 8),
          Row(children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              // .set-lang-btn.on marks the current option
              Expanded(
                child: GestureDetector(
                  onTap: () => pick == null ? toast(context, '${options[i]}: coming soon') : pick(i),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    decoration: BoxDecoration(
                        color: i == on ? const Color(0xFFFFF6E3) : Colors.white,
                        border: Border.all(color: i == on ? NeshColors.chili : NeshColors.fieldBorder, width: 2),
                        borderRadius: BorderRadius.circular(12)),
                    child: T(options[i],
                        maxLines: 1, style: _bold.copyWith(color: i == on ? const Color(0xFF8A5800) : NeshColors.ink)),
                  ),
                ),
              ),
            ],
          ]),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: EdgeInsets.zero, children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 32, 24, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: _Back(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const T('NESH',
                    style: TextStyle(fontSize: 12, letterSpacing: 1.5, fontWeight: FontWeight.w700, color: NeshColors.chili)),
                const SizedBox(height: 4),
                T('Settings', style: GoogleFonts.fraunces(fontSize: 30, fontWeight: FontWeight.w700, color: NeshColors.ink)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                GestureDetector(
                  onTap: () => Navigator.pushNamed(context, '/account'),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: _box(12),
                    child: const Row(children: [
                      Expanded(child: T('Account', style: _bold)),
                      T('›', style: TextStyle(fontSize: 22, height: 1, color: NeshColors.chili)),
                    ]),
                  ),
                ),
                _group(context, 'Language', const ['English', 'മലയാളം'], on: Lang.ml ? 1 : 0, pick: (i) => Lang.set(i == 1)),
                _group(context, 'Appearance', const ['☀️ Light', '🌙 Dark', 'Auto']),
              ]),
            ),
          ]),
        ),
      );
}

// .btn-back: the same chevron polyline as index.html
class _Back extends StatelessWidget {
  const _Back();

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.maybePop(context),
        child: SvgPicture.string(
            '<svg viewBox="0 0 24 24" fill="none" stroke="#C97F00" stroke-width="2"><polyline points="15 18 9 12 15 6"/></svg>',
            width: 22,
            height: 22),
      );
}
