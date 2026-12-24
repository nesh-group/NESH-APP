import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/location.dart';

// Image banners from the "banners" path. Zone banners wait for Task 7.
class Posters extends StatefulWidget {
  const Posters({super.key});

  @override
  State<Posters> createState() => _PostersState();
}

class _PostersState extends State<Posters> {
  StreamSubscription<DatabaseEvent>? _sub;
  List<Map> _home = [];
  List<Zone> _zones = [];
  StreamSubscription? _zoneSub;
  var _popupShown = false;
  static var _popupDone = false; // once per app open

  @override
  void initState() {
    super.initState();
    _zoneSub = Locations.zones()
        .listen((z) => setState(() => _zones = z), onError: (_) {});
    Locations.current.addListener(_refresh);
    _sub = FirebaseDatabase.instance.ref('banners').onValue.listen((event) {
      final v = event.snapshot.value;
      final all = v is Map ? v.values : (v is List ? v : const []);
      final now = DateTime.now().millisecondsSinceEpoch;
      final live = all.whereType<Map>().where((b) {
        final exp = b['exp'];
        return '${b['img'] ?? ''}'.startsWith('http') &&
            !(exp is num && exp > 0 && exp <= now);
      }).toList()
        ..sort((a, b) => ((a['ts'] as num?) ?? 0)
            .compareTo((b['ts'] as num?) ?? 0));
      if (!mounted) return;
      setState(() => _home = live.where((b) => b['home'] == true).toList());
      final popups = live.where((b) => b['popup'] == true && _zoneOk(b));
      if (popups.isNotEmpty && !_popupShown && !_popupDone) {
        _popupShown = _popupDone = true;
        _popup(popups.first);
      }
    }, onError: (_) {});
  }

  void _refresh() => setState(() {});

  bool _zoneOk(Map b) {
    final at = Locations.current.value;
    final inside = at == null
        ? <Zone>[]
        : _zones.where((z) => z.contains(at.lat, at.lng)).toList();
    final shop = b['zoneShopId'];
    if (shop != null &&
        at != null &&
        _zones.isNotEmpty &&
        !inside.any((z) => z.shopIds.contains('$shop'))) {
      return false;
    }
    final zones = b['zones'];
    return zones is! List ||
        zones.isEmpty ||
        inside.any((z) => zones.contains(z.id));
  }

  // .nesh-pop: image card, back button, 4 second bar
  void _popup(Map banner) => showDialog(
        context: context,
        barrierColor: const Color(0xB8000000),
        builder: (c) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .78, maxWidth: 420),
                child: _image(banner),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: GestureDetector(
                  onTap: () => Navigator.pop(c),
                  child: Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: Color(0x8C000000), shape: BoxShape.circle),
                    child: SvgPicture.string(
                        '<svg viewBox="0 0 24 24" fill="none" stroke="#2B2410" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><polyline points="15 18 9 12 15 6"/></svg>',
                        width: 22,
                        height: 22),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 1, end: 0),
                  duration: const Duration(seconds: 4),
                  onEnd: () {
                    if (c.mounted && ModalRoute.of(c)?.isCurrent == true) Navigator.pop(c);
                  },
                  builder: (_, v, __) => FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: v,
                      child: Container(height: 4, color: const Color(0xE6FFFFFF))),
                ),
              ),
            ]),
          ),
        ),
      );

  Widget _image(Map b) => GestureDetector(
        onTap: () {
          final link = Uri.tryParse('${b['link'] ?? ''}');
          if (link != null && link.scheme == 'https') {
            launchUrl(link, mode: LaunchMode.externalApplication);
          }
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.network('${b['img']}',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink()),
        ),
      );

  @override
  void dispose() {
    _auto?.cancel();
    _pages.dispose();
    _sub?.cancel();
    _zoneSub?.cancel();
    Locations.current.removeListener(_refresh);
    super.dispose();
  }

  // makeSlider() in index.html: moves every 4s, shows "1/3" and dots
  final _pages = PageController();
  Timer? _auto;
  var _index = 0;

  void _schedule(int count) {
    _auto?.cancel();
    if (count < 2) return;
    _auto = Timer(const Duration(seconds: 4), () {
      if (!mounted || !_pages.hasClients) return;
      _pages.animateToPage((_pages.page ?? 0).round() + 1,
          duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
    });
  }

  @override
  Widget build(BuildContext context) {
    final list = _home.where(_zoneOk).toList();
    final n = list.length;
    if (n == 0) return const SizedBox.shrink();
    if (!(_auto?.isActive ?? false)) _schedule(n);
    final current = _index % n;
    return Column(children: [
      SizedBox(
        height: 140, // .poster-slide
        child: Stack(children: [
          PageView.builder(
            controller: _pages,
            itemCount: n > 1 ? null : 1, // endless, so the last wraps to the first
            onPageChanged: (i) {
              setState(() => _index = i);
              _schedule(n);
            },
            itemBuilder: (_, i) => Padding(padding: const EdgeInsets.all(4), child: SizedBox.expand(child: _image(list[i % n]))),
          ),
          if (n > 1)
            Positioned(
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: const Color(0x9E2B2410), borderRadius: BorderRadius.circular(999)),
                child: Text('${current + 1}/$n',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white)),
              ),
            ),
        ]),
      ),
      if (n > 1)
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < n; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == current ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                    color: i == current ? const Color(0xFF2B2410) : const Color(0xFFE9DDB0),
                    borderRadius: BorderRadius.circular(6)),
              ),
          ]),
        ),
    ]);
  }
}
