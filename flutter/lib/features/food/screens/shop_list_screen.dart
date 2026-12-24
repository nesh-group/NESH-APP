import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/lang.dart';
import 'dart:async';
import 'dart:math';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app/theme.dart';
import '../../../core/location.dart';
import '../../../core/road.dart';
import 'trending_screen.dart';
import 'food_menu_screen.dart';
import 'story_screen.dart';
import '../../../core/shop_service.dart';
import '../../../shared/models/shop.dart';
import '../../../shared/widgets/common.dart';

class ShopListScreen extends StatefulWidget {
  const ShopListScreen({super.key});

  @override
  State<ShopListScreen> createState() => _ShopListScreenState();
}

class _ShopListScreenState extends State<ShopListScreen> {
  List<Shop>? _shops;
  List<Zone>? _zones;
  List _order = [];
  String? _error;
  var _query = '';
  var _openOnly = false;
  var _sort = 'rel'; // rel, rating, dist
  var _minRating = 0.0;
  var _minPrice = 0.0, _maxPrice = 0.0; // 0 = no limit
  final _subs = <StreamSubscription>[];
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _load();
    // live shop changes: reload quietly, the list stays on screen
    _subs.add(ShopService.changes().listen((_) async {
      try {
        final shops = await ShopService.fetchShops();
        if (mounted) setState(() => _shops = shops);
      } catch (_) {}
    }));
    _subs.add(Locations.zones().listen((z) => setState(() => _zones = z),
        onError: (_) => setState(() => _zones = [])));
    _subs.add(FirebaseDatabase.instance
        .ref('app_config/shopOrder/hotel')
        .onValue
        .listen((e) {
      final v = e.snapshot.value;
      setState(() => _order =
          v is List ? v : (v is Map ? v.values.toList() : const []));
    }, onError: (_) {}));
    Locations.current.addListener(_refresh);
    _clock = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _clock?.cancel();
    Locations.current.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final shops = await ShopService.fetchShops();
      if (mounted) setState(() {
        _shops = shops;
        _error = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn\u2019t load shops \u2014 your internet looks very slow or offline.');
    }
  }

  bool _isFood(Shop s) =>
      s.raw['status'] == 'active' &&
      s.raw['businessType'] != 'groceries' &&
      s.raw['businessType'] != 'online_shop' &&
      '${s.raw['opCategory'] ?? ''}'.trim().toLowerCase() != 'pravasi hampers';

  List<Shop> _visible(Place? at) {
    final zones = _zones!;
    final out = _shops!.where((s) {
      if (!_isFood(s)) return false;
      if (_openOnly && _closed(s)) return false;
      if (_minRating > 0 && _rating(s) < _minRating) return false;
      if ((_minPrice > 0 || _maxPrice > 0) &&
          !_prices(s).any((p) => p >= _minPrice && (_maxPrice <= 0 || p <= _maxPrice))) return false;
      if (!'${s.name} ${s.raw['cuisine'] ?? ''}'.toLowerCase().contains(_query)) return false;
      if (at == null || zones.isEmpty) return true;
      return zones.any(
          (z) => z.shopIds.contains(s.id) && z.contains(at.lat, at.lng));
    }).toList();
    int rank(Shop s) {
      final i = _order.indexOf(s.id);
      return i < 0 ? 1 << 20 : i;
    }

    out.sort((a, b) => rank(a).compareTo(rank(b)));
    double km(Shop s) => double.tryParse(_distance(s, at)?.split(' ').first ?? '') ?? 1e9;
    if (_sort == 'rating') out.sort((a, b) => _rating(b).compareTo(_rating(a)));
    if (_sort == 'dist') out.sort((a, b) => km(a).compareTo(km(b)));
    return out;
  }

  double _rating(Shop s) => double.tryParse('${s.raw['rating'] ?? ''}') ?? 0;

  Iterable<double> _prices(Shop s) {
    final src = s.raw['items'];
    final list = src is Map ? src.values : (src is List ? src : const []);
    return list.whereType<Map>().map((i) => double.tryParse('${i['price']}') ?? 0).where((p) => p > 0);
  }

  void _clearFilters() {
    _sort = 'rel';
    _minRating = 0;
    _openOnly = false;
    _minPrice = 0;
    _maxPrice = 0;
  }

  // .ff-sheet
  void _filterSheet() {
    var top = 0.0;
    for (final s in _shops ?? <Shop>[]) {
      for (final p in _prices(s)) {
        if (p > top) top = p;
      }
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheet) => StatefulBuilder(builder: (sheet, redraw) {
        void change(VoidCallback f) {
          setState(f);
          redraw(() {});
        }

        Widget section(String t) => Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 8),
            child: T(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)));
        Widget opts(List<Widget> c) => Wrap(spacing: 8, runSpacing: 8, children: c);
        Widget opt(String t, bool on, VoidCallback f) => _chip(t, on, () {}, tap: () => change(f));
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const T('Filters', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              section('Sort by'),
              opts([
                opt('Relevance', _sort == 'rel', () => _sort = 'rel'),
                opt('Rating: High to Low', _sort == 'rating', () => _sort = 'rating'),
                opt('Distance: Near to Far', _sort == 'dist', () => _sort = 'dist'),
              ]),
              section('Rating'),
              opts([
                for (final r in const [0.0, 3.5, 4.0, 4.5])
                  opt(r == 0 ? 'Any' : '$r+', _minRating == r, () => _minRating = r),
              ]),
              section('Price (item price)'),
              if (top > 0) ...[
                Text(_minPrice == 0 && _maxPrice == 0
                    ? tr('Any price')
                    : '\u20B9${_minPrice.round()} - \u20B9${(_maxPrice == 0 ? top : _maxPrice).round()}'),
                RangeSlider(
                  min: 0,
                  max: top,
                  values: RangeValues(_minPrice.clamp(0, top).toDouble(),
                      (_maxPrice == 0 ? top : _maxPrice).clamp(0, top).toDouble()),
                  onChanged: (v) => change(() {
                    _minPrice = v.start.roundToDouble();
                    _maxPrice = v.end >= top ? 0 : v.end.roundToDouble();
                  }),
                ),
              ],
              section('Availability'),
              opt('\u{1F7E2} Open now', _openOnly, () => _openOnly = !_openOnly),
              const SizedBox(height: 18),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                TextButton(onPressed: () => change(_clearFilters), child: const T('Clear all')),
                FilledButton(onPressed: () => Navigator.pop(sheet), child: const T('Show restaurants')),
              ]),
            ]),
          ),
        );
      }),
    );
  }

  // Road distance once it arrives, until then straight line x 1.25 like the web app.
  String? _distance(Shop s, Place? at) {
    final p = '${s.raw['location'] ?? ''}'.split(',');
    if (at == null || p.length != 2) return null;
    final lat = double.tryParse(p[0].trim()), lng = double.tryParse(p[1].trim());
    if (lat == null || lng == null) return null;
    final road = Road.km(lat, lng, at.lat, at.lng, () {
      if (mounted) _refresh();
    });
    if (road != null) return '${road.toStringAsFixed(1)} km';
    double r(double d) => d * pi / 180;
    final a = pow(sin(r(lat - at.lat) / 2), 2) +
        cos(r(at.lat)) * cos(r(lat)) * pow(sin(r(lng - at.lng) / 2), 2);
    return '${(12742 * asin(sqrt(a)) * 1.25).toStringAsFixed(1)} km';
  }

  bool _closed(Shop s) {
    final u = s.raw['shopUnavailable'];
    if (u != null && u != false && u != '') return true;
    if (s.raw['hoursEnabled'] != true) return false;
    int? mins(dynamic t) {
      final p = '${t ?? ''}'.split(':');
      if (p.length != 2) return null;
      final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
      return h == null || m == null ? null : h * 60 + m;
    }

    final open = mins(s.raw['openTime']), close = mins(s.raw['closeTime']);
    if (open == null || close == null || open == close) return false;
    final n = DateTime.now();
    final now = n.hour * 60 + n.minute;
    final isOpen = open < close
        ? now >= open && now < close
        : now >= open || now < close;
    return !isOpen;
  }

  Widget _chip(String label, bool on, VoidCallback toggle, {VoidCallback? tap}) => GestureDetector(
        onTap: tap ?? () => setState(toggle),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
              color: on ? NeshColors.ink : Colors.white,
              border: Border.all(width: 1.5, color: on ? NeshColors.ink : const Color(0xFFE6DAB0)),
              borderRadius: BorderRadius.circular(99)),
          child: T(label,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: on ? const Color(0xFFFFD54A) : const Color(0xFF4A3A00))),
        ),
      );

  Widget _pill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: const Color(0x61000000), borderRadius: BorderRadius.circular(999)),
        child: Text(text, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white)),
      );

  // .food-card
  Widget _restCard(Shop s, bool closed, String? km) {
    final banner = '${s.raw['bannerImage'] ?? ''}', image = '${s.raw['image'] ?? ''}';
    final category = '${s.raw['opCategory'] ?? ''}'.trim();
    final cuisine = '${s.raw['cuisine'] ?? ''}';
    final forTwo = s.raw['priceForTwo'];
    const blank = ColoredBox(color: Color(0xFF222222));
    Widget net(String url, Widget fallback) => url.startsWith('http')
        ? Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback)
        : fallback;
    Widget photo = net(banner.isEmpty ? image : banner, net(image, blank));
    if (closed) {
      // grayscale(1) brightness(.7)
      photo = ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            .149, .501, .050, 0, 0, //
            .149, .501, .050, 0, 0,
            .149, .501, .050, 0, 0,
            0, 0, 0, 1, 0,
          ]),
          child: photo);
    }
    final tag = closed ? 'Closed' : category;
    return Container(
      height: 210,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [BoxShadow(color: Color(0x2E2B2410), blurRadius: 22, offset: Offset(0, 8))]),
      child: GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FoodMenuScreen(shop: s, closed: closed))),
        child: Stack(fit: StackFit.expand, children: [
          photo,
          const DecoratedBox(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      stops: [0, .45, .7],
                      colors: [Color(0xDB000000), Color(0x59000000), Color(0x00000000)]))),
          Positioned(top: 10, right: 10, child: StoryRing(shopId: s.id, title: s.name,
              onItem: (_) => Navigator.push(context, MaterialPageRoute(builder: (_) => FoodMenuScreen(shop: s))))),
          if (tag.isNotEmpty)
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                    color: closed ? const Color(0xFF444444) : const Color(0xFFFFD54A),
                    borderRadius: BorderRadius.circular(999)),
                child: T(tag,
                    style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: closed ? Colors.white : NeshColors.ink)),
              ),
            ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 12,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.name,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.2, color: Colors.white)),
              const SizedBox(height: 3),
              Text(cuisine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: Color(0xE6FFFFFF))),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                if (km != null) _pill('\u{1F4CD} $km'),
                if (forTwo != null) _pill('\u20B9$forTwo for two'),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final at = Locations.current.value;
    Widget body;
    if (_error != null) {
      body = EmptyView(_error!, onRetry: _load);
    } else if (_shops == null || _zones == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final shops = _visible(at);
      body = shops.isEmpty
          ? EmptyView(_query.isNotEmpty ? 'No shops found.' : 'No restaurants deliver to this location yet.')
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                itemCount: shops.length,
                itemBuilder: (_, i) {
                  final s = shops[i];
                  final closed = _closed(s);
                  final km = _distance(s, at);
                  return _restCard(s, closed, km);
                },
              ),
            );
    }
    return Scaffold(
      appBar: AppBar(
        title: ListTile(
          contentPadding: EdgeInsets.zero,
          title: T(at?.name ?? 'Choose delivery location',
              maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: const T('Tap to change'),
          onTap: () => Navigator.pushNamed(context, '/location'),
        ),
      ),
      body: Column(children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
          child: Row(children: [
            _chip('Filters', _sort != 'rel' || _minRating > 0 || _openOnly || _minPrice > 0 || _maxPrice > 0,
                () {}, tap: _filterSheet),
            const SizedBox(width: 8),
            _chip('\u2B50 Rating 4.0+', _minRating >= 4, () => _minRating = _minRating >= 4 ? 0 : 4),
            const SizedBox(width: 8),
            _chip('\u{1F7E2} Open now', _openOnly, () => _openOnly = !_openOnly),
            const SizedBox(width: 8),
            _chip('\u{1F4CD} Nearest', _sort == 'dist', () => _sort = _sort == 'dist' ? 'rel' : 'dist'),
            const SizedBox(width: 8),
            _chip('Top rated', _sort == 'rating', () => _sort = _sort == 'rating' ? 'rel' : 'rating'),
            const SizedBox(width: 8),
            _chip('\u{1F6CD}\uFE0F Trending', false, () {},
                tap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TrendingScreen()))),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            decoration: InputDecoration(
                hintText: tr('Search restaurants or cuisine'),
                // .field with the search icon from index.html
                prefixIcon: Padding(
                  padding: const EdgeInsets.all(14),
                  child: SvgPicture.string(
                      '<svg viewBox="0 0 24 24" fill="none" stroke="#C97F00" stroke-width="2"><circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>',
                      width: 16,
                      height: 16),
                ),
                filled: true,
                fillColor: NeshColors.fieldBg,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: NeshColors.fieldBorder, width: 1.5)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: NeshColors.fieldBorder, width: 1.5))),
          ),
        ),
        Expanded(child: body),
      ]),
    );
  }
}
