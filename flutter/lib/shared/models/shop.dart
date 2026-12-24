/// A shop from api.neshapp.in (same fields as Firebase restaurants/{id}),
/// mapped the way index.html builds its RESTAURANTS list.
class Shop {
  final String id;
  final String name;
  final Map<String, dynamic> raw;

  Shop(this.id, Map<String, dynamic> source)
      : raw = _map(source),
        name = '${source['restaurantName'] ?? source['name'] ?? 'Restaurant'}';

  static double _num(dynamic v) => double.tryParse('${v ?? ''}') ?? 0;

  static List<Map> _list(dynamic v) =>
      (v is Map ? v.values : (v is List ? v : const [])).whereType<Map>().toList();

  static Map<String, dynamic> _map(Map<String, dynamic> v) {
    final out = Map<String, dynamic>.from(v);
    final type = v['businessType'];
    final mart = type == 'groceries' || (v['goSeries'] != null && v['goSeries'] != false);
    // food price tiers and operator markup (priceBump, markupFor)
    final charges = v['deliveryCharges'];
    final tiers = mart ? _list(v['martRanges']) : _list(charges is Map ? charges['freeTiers'] : null);
    final markups = _list(v['priceMarkup']);

    double added(Map m, double price) {
      final unit = m['unit'];
      if (_num(m['customerPrice']) > 0 || (unit != null && unit != '' && unit != 'piece')) return 0;
      var sum = 0.0;
      for (final t in tiers) {
        if (price >= _num(t['min']) && (t['max'] == null || price < _num(t['max']))) {
          if (_num(t['add']) > 0) sum += _num(t['add']).round();
          break;
        }
      }
      for (final t in markups) {
        final max = t['max'];
        if (price > 0 && price >= _num(t['min']) && (max == null || max == '' || price <= _num(max))) {
          final a = _num(t['add']);
          if (a > 0) sum += (t['type'] == 'pct' ? price * a / 100 : a).round();
          break;
        }
      }
      return sum;
    }

    final items = <Map<String, dynamic>>[];
    final menu = v['menu'];
    Iterable<MapEntry<dynamic, dynamic>> entries = const [];
    if (menu is Map) {
      entries = menu.entries;
    } else if (menu is List) {
      entries = menu.asMap().entries;
    }
    for (final e in entries) {
      final m = e.value;
      if (m is! Map || m['unavailable'] == true) continue;
      final base = _num(m['price']);
      final customer = _num(m['customerPrice']);
      var price = customer > 0 && type != 'groceries' ? customer : base + added(m, base);

      // portion sizes (Quarter, Half, Full ...)
      final names = [for (final s in (m['sizes'] is List ? m['sizes'] as List : const [])) if (s != null) '$s'];
      final sizePrices = <String, double>{};
      final shopSizes = m['sizePrices'];
      if (shopSizes is Map && names.length > 1 && type != 'groceries' && type != 'online_shop') {
        for (final s in names) {
          final raw = _num(shopSizes[s]);
          if (raw <= 0) continue;
          double of(String key) => m[key] is Map ? _num((m[key] as Map)[s]) : 0;
          final own = of('customerSizePrices');
          var p = own > 0 ? own : raw + added({...m, 'customerPrice': 0}, raw);
          final offerCustomer = of('offerCustomerSizePrices'), offer = of('offerSizePrices');
          if (offerCustomer > 0 && offerCustomer < p) {
            p = offerCustomer;
          } else if (offer > 0 && offer < raw) {
            p = p - (raw - offer) < 1 ? 1 : p - (raw - offer);
          }
          sizePrices[s] = p;
        }
      }

      double? mrp;
      if (sizePrices.length > 1) {
        price = sizePrices.values.first;
      } else {
        final offer = _num(m['offerPrice']), offerCustomer = _num(m['offerCustomerPrice']);
        if (offerCustomer > 0 && offerCustomer < price) {
          mrp = price;
          price = offerCustomer;
        } else if (offer > 0 && offer < base) {
          mrp = price;
          price = price - (base - offer) < 1 ? 1 : price - (base - offer);
        }
      }

      final lcp = _num(m['lastCallPrice']), lcq = _num(m['lastCallQty']).floor(), lce = _num(m['lastCallEndsAt']);
      final unit = '${m['unit'] ?? ''}';
      Map<String, dynamic> lc = {};
      if ((type == null || type == 'hotel') && sizePrices.length < 2 && (unit == '' || unit == 'piece') &&
          lcp > 0 && lcp < base && lcq > 0 && lce > DateTime.now().millisecondsSinceEpoch) {
        final was = mrp != null && mrp > price ? mrp : price;
        if (lcp < was) {
          lc = {'normPrice': price, 'normMrp': mrp, 'lcEnds': lce, 'lcQty': lcq};
          mrp = was;
          price = lcp;
        }
      }

      final lcSizes = <String, Map>{};
      final ends = _num(m['lastCallEndsAt']), left = _num(m['lastCallQty']).floor();
      var prices = m['lastCallPrices'];
      if (prices is! Map && m['lastCallSize'] != null) prices = {m['lastCallSize']: m['lastCallPrice']};
      if ((type == null || type == 'hotel') && sizePrices.length > 1 && prices is Map &&
          left > 0 && ends > DateTime.now().millisecondsSinceEpoch) {
        for (final s in sizePrices.keys.toList()) {
          final lp = _num(prices[s]), cur = sizePrices[s]!;
          if (lp <= 0 || lp >= cur) continue;
          final u = m['lastCallUnits'] is Map ? _num(m['lastCallUnits'][s]).floor() : 0;
          lcSizes[s] = {'units': u > 0 ? u : ({'Quarter': 1, 'Half': 2, 'Full': 4}[s] ?? 1), 'normPrice': cur};
          sizePrices[s] = lp;
        }
        if (lcSizes.isNotEmpty) {
          final first = sizePrices.keys.first;
          lc = {'lcSizes': lcSizes, 'lcEnds': ends, 'lcQty': left,
            'normPrice': lcSizes[first]?['normPrice'] ?? price, 'normMrp': null};
          if (lcSizes[first] != null) mrp = price;
          price = sizePrices[first]!;
        }
      }

      items.add({
        'rating': m['rating'],
        'ratingCount': m['ratingCount'],
        ...lc,
        'id': '${m['id'] ?? e.key}',
        'name': '${m['name'] ?? 'Item'}',
        'desc': '${m['desc'] ?? ''}',
        'image': '${m['photo'] ?? ''}',
        'unit': '${m['unit'] ?? 'piece'}',
        'price': price,
        'offerMrp': mrp,
        'sizes': sizePrices.length > 1 ? sizePrices.keys.toList() : <String>[],
        'sizePrices': sizePrices,
        'soldOut': m['soldOut'],
        'outOfStock': m['outOfStock'],
        'available': m['available'],
      });
    }

    final count = _num(v['ratingCount']);
    out['items'] = items;
    out.remove('menu');
    out['cuisine'] = '${v['address'] ?? 'Local restaurant'}';
    out['image'] = '${v['photo'] ?? ''}';
    out['bannerImage'] = '${v['bannerPhoto'] ?? ''}';
    out['rating'] = ((4.5 * 40 + _num(v['ratingSum'])) / (40 + count)).toStringAsFixed(1);
    return out;
  }
}
