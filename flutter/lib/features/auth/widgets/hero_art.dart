import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The login artwork, with the same rider and taxi loop as index.html.
class HeroArt extends StatefulWidget {
  const HeroArt({super.key});

  @override
  State<HeroArt> createState() => _HeroArtState();
}

class _HeroArtState extends State<HeroArt> with SingleTickerProviderStateMixin {
  // 88 s is a whole number of both loops (11 s and 8 s), so there is no jump.
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 88))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _mover(Size s, String name, double left, double top, double width,
      double seconds, double from, double to) {
    final t = (_c.value * 88 % seconds) / seconds;
    final back = t >= .5;
    final p = back ? (1 - t) * 2 : t * 2;
    return Positioned(
      left: s.width * (left + from + (to - from) * p),
      top: s.height * top,
      width: s.width * width,
      // second picture faces the other way for the return trip
      child: Image.asset('assets/$name${back ? '-b' : ''}.img', gaplessPlayback: true),
    );
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 672 / 328,
        child: ClipRect(
          child: LayoutBuilder(builder: (_, box) {
            final s = box.biggest;
            return AnimatedBuilder(
              animation: _c,
              builder: (_, __) => Stack(children: [
                Positioned.fill(child: SvgPicture.asset('assets/lg-art.svg')),
                _mover(s, 'lg-rider', .2277, .4299, .2604, 11, -.53, .77),
                _mover(s, 'lg-taxi', .5982, .5793, .2902, 8, .40, -.90),
              ]),
            );
          }),
        ),
      );
}
