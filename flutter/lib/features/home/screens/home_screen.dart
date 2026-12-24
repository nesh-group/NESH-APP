import '../../../core/lang.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app/theme.dart';
import '../../../core/abroad.dart';
import '../../../core/location.dart';
import '../../../core/session.dart';
import '../../../shared/widgets/common.dart';
import '../widgets/posters.dart';
import '../../profile/widgets/account_dropdown.dart';
import 'package:geolocator/geolocator.dart';
import '../../profile/screens/settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // icon, title, subtitle, image
  static const _cards = [
    ['🍔', 'Food', 'Order from restaurants near you', 'assets/food.webp'],
    ['🛒', 'Groceries', 'Daily essentials, delivered fast', 'assets/groceries.webp'],
    ['', 'NESH Mart', 'Shop products, delivered to you', 'assets/online-shop.webp'],
    ['🚕', 'Taxi', 'Book a ride, anywhere you go', 'assets/taxi.webp'],
    ['🚌', 'Bus', 'See live bus location & stops',
      'https://images.unsplash.com/photo-1570125909517-53cb21c89ff2?w=600&q=70'],
    ['🎁', 'Pravasi Hampers', 'Gifts from the heart, across every mile', 'assets/pravasi.webp'],
  ];

  TextStyle _pop(double size, [Color color = NeshColors.ink]) =>
      GoogleFonts.poppins(fontSize: size, fontWeight: FontWeight.w700, color: color);

  Widget _box(Widget child, double size, double radius) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(radius)),
        child: child,
      );

  // the gradient strip used by the location and orders cards
  Widget _strip(String icon, String title, String sub, List<Color> colors,
          Color text, VoidCallback onTap, {bool location = false}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
              gradient: LinearGradient(colors: colors),
              borderRadius: BorderRadius.circular(location ? 18 : 16)),
          child: Row(children: [
            _box(T(icon, style: const TextStyle(fontSize: 20)), location ? 44 : 38, 12),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                T(title,
                    style: location
                        ? TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: text)
                        : _pop(14, text)),
                T(sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: location ? _pop(15.5, text) : TextStyle(fontSize: 11.5, color: text)),
              ]),
            ),
            _chevron(location ? '#2B2410' : '#fff'),
          ]),
        ),
      );

  // SVGs copied from index.html
  static const _gear = '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#FFD54A" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09a1.65 1.65 0 0 0-1-1.51 1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09a1.65 1.65 0 0 0 1.51-1 1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33h0a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51h0a1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82v0a1.65 1.65 0 0 0 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>';
  static const _user = '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#FFD54A" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>';
  static const _tick = '<svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="#1BA672" stroke-width="3"><polyline points="20 6 9 17 4 12"/></svg>';

  static Widget _chevron(String stroke) => SvgPicture.string(
      '<svg viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2.5"><polyline points="9 18 15 12 9 6"/></svg>',
      width: 16,
      height: 16);

  // #screen-category .cat-header-right .account-btn
  Widget _round(String icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
              color: NeshColors.ink,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Color(0x472B2410), blurRadius: 12, offset: Offset(0, 4))]),
          child: SvgPicture.string(icon, width: 16, height: 16),
        ),
      );

  Widget _card(BuildContext context, List<String> c) {
    final image = (c[3].startsWith('http') ? NetworkImage(c[3]) : AssetImage(c[3]))
        as ImageProvider;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: GestureDetector(
        onTap: () => c[1] == 'Food'
            ? Navigator.pushNamed(context, '/shops')
            : null,
        child: Container(
          height: 168,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            image: DecorationImage(image: image, fit: BoxFit.cover),
            boxShadow: const [
              BoxShadow(color: Color(0x2E2B2410), blurRadius: 24, offset: Offset(0, 10))
            ],
          ),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, .45, 1],
                  colors: [Color(0x0D140F05), Color(0x26140F05), Color(0xD1140F05)]),
            ),
            child: Stack(children: [
              Positioned(
                  top: 14,
                  left: 14,
                  child: _box(
                      c[0].isEmpty
                          ? Image.asset('assets/mart-icon.img', width: 46, height: 46, fit: BoxFit.cover)
                          : T(c[0], style: const TextStyle(fontSize: 23)),
                      46,
                      13)),
              Positioned(
                  top: 16,
                  right: 14,
                  child: _box(_chevron('#241F1B'), 32, 16)),
              Positioned(
                left: 18,
                right: 18,
                bottom: 16,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  T(c[1],
                      style: GoogleFonts.fraunces(
                          fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
                  const SizedBox(height: 4),
                  T(c[2], style: const TextStyle(fontSize: 13, color: Colors.white)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Session.refresh();
    return Scaffold(
        body: ListView(padding: EdgeInsets.zero, children: [
          CustomPaint(
            painter: _HeadShade(),
            child: Padding(
            padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 12, 16, 38),
            child: Column(children: [
              Row(children: [
                Expanded(
                  child: ValueListenableBuilder<String?>(
                    valueListenable: Session.name,
                    builder: (_, n, __) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      T('HI, ${(n == null || n.isEmpty ? 'friend' : n.split(' ').first).toUpperCase()}',
                          style: _pop(21)),
                      if (n != null)
                        Container(
                          margin: const EdgeInsets.only(top: 5),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              border: Border.all(color: NeshColors.leaf, width: 1.5),
                              borderRadius: BorderRadius.circular(20)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            SvgPicture.string(_tick, width: 12, height: 12),
                            const SizedBox(width: 4),
                            const T('VERIFIED',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: NeshColors.leaf)),
                          ]),
                        ),
                    ]),
                  ),
                ),
                _round(_gear, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))),
                const SizedBox(width: 10),
                Builder(builder: (context) => _round(_user, () => showAccountDropdown(context))),
              ]),
              const SizedBox(height: 14),
              ValueListenableBuilder<Place?>(
                valueListenable: Locations.current,
                builder: (context, place, _) => _strip(
                    '📍',
                    'DELIVER TO',
                    place?.name ?? 'Select your location',
                    const [NeshColors.marigold, Color(0xFFD69E00)],
                    NeshColors.ink,
                    () => Navigator.pushNamed(context, '/location'),
                    location: true),
              ),
            ]),
          )),
          const _LocSuggest(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Posters(),
              const SizedBox(height: 18),
              _strip('📦', 'Your Orders', 'Track live orders & view order history',
                  const [NeshColors.leaf, Color(0xFF0C6E4A)], Colors.white,
                  () {}),
              const SizedBox(height: 18),
              T('What are you looking for?', style: _pop(18)),
              const SizedBox(height: 18),
              // abroad: only Pravasi, Food, Groceries, in that order (html.nesh-abroad-cat)
              ValueListenableBuilder<bool>(
                valueListenable: Abroad.value,
                builder: (context, abroad, _) => Column(children: [
                  for (final c in abroad ? [_cards[5], _cards[0], _cards[1]] : _cards) _card(context, c),
                ]),
              ),
            ]),
          ),
        ]),
      );
  }
}

// .loc-suggest: shown when there is no position and it can't be detected
class _LocSuggest extends StatefulWidget {
  const _LocSuggest();

  @override
  State<_LocSuggest> createState() => _LocSuggestState();
}

class _LocSuggestState extends State<_LocSuggest> {
  var _off = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    try {
      final on = await Geolocator.isLocationServiceEnabled();
      final p = await Geolocator.checkPermission();
      final off = !on || p == LocationPermission.denied || p == LocationPermission.deniedForever;
      if (mounted) setState(() => _off = off);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Place?>(
        valueListenable: Locations.current,
        builder: (context, place, _) => !_off || place != null
            ? const SizedBox.shrink()
            : Container(
                color: NeshColors.marigold,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(children: [
                  const Expanded(
                    child: T('\u{1F4CD} Location is off \u2014 turn it on to see nearby shops',
                        style: TextStyle(fontSize: 12.5, height: 1.35, fontWeight: FontWeight.w700, color: NeshColors.ink)),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () async {
                      await _locOffPopup(context);
                      _check();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(color: NeshColors.ink, borderRadius: BorderRadius.circular(10)),
                      child: const T('Turn on',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFFFFD54A))),
                    ),
                  ),
                ]),
              ),
      );
}

// #screen-category .sw-head: two soft radial patches over a vertical gradient
class _HeadShade extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.clipRect(box);
    canvas.drawRect(
        box,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, .55, 1],
              colors: [Color(0xFFF7C61F), Color(0xFFF2B705), Color(0xFFE3A500)]).createShader(box));
    void patch(Offset at, double rx, double ry, Color color) {
      final r = Rect.fromCircle(center: Offset.zero, radius: rx);
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.scale(1, ry / rx);
      canvas.drawCircle(Offset.zero, rx,
          Paint()..shader = RadialGradient(colors: [color, color.withAlpha(0)]).createShader(r));
      canvas.restore();
    }

    patch(Offset(size.width * .92, size.height * .08), 84, 84, const Color(0x57FFFFFF));
    patch(Offset(size.width * -.06, size.height), 130, 101, const Color(0x4DA87B00));
  }

  @override
  bool shouldRepaint(_HeadShade old) => false;
}

// #loc-off-overlay
Future<void> _locOffPopup(BuildContext context) => showDialog(
      context: context,
      barrierColor: const Color(0x8C241F1B),
      builder: (c) {
        Widget button(String label, Color color, VoidCallback onTap) => GestureDetector(
              onTap: onTap,
              child: Container(
                alignment: Alignment.center,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
                child: T(label,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: NeshColors.ink)),
              ),
            );
        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('\u{1F4CD}', textAlign: TextAlign.center, style: TextStyle(fontSize: 44, height: 1)),
                const SizedBox(height: 8),
                T('Turn on location',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.fraunces(fontSize: 19, fontWeight: FontWeight.w700, color: NeshColors.ink)),
                const SizedBox(height: 8),
                const T('Please turn on your location to find nearby shops, taxis and delivery.',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.5, color: NeshColors.ink)),
                const SizedBox(height: 4),
                const T('Once it is on, tap the button to try again.',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, height: 1.5, color: Color(0xFF6B5E3D))),
                const SizedBox(height: 16),
                button('Turn on location', NeshColors.marigold, () async {
                  if (!await Geolocator.isLocationServiceEnabled()) {
                    await Geolocator.openLocationSettings();
                    return;
                  }
                  var p = await Geolocator.checkPermission();
                  if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
                  if (p == LocationPermission.deniedForever) {
                    await Geolocator.openAppSettings();
                  } else if (p != LocationPermission.denied && c.mounted) {
                    Navigator.pop(c);
                    if (context.mounted) await Navigator.pushNamed(context, '/location');
                  }
                }),
                // .loc-cancel-btn
                GestureDetector(
                  onTap: () => Navigator.pop(c),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                        border: Border.all(color: NeshColors.fieldBorder, width: 1.5),
                        borderRadius: BorderRadius.circular(12)),
                    child: const T('Not now',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF6B5E3D))),
                  ),
                ),
              ]),
            ),
          ),
        );
      },
    );
