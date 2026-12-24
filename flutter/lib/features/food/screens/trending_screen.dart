import 'package:flutter/material.dart';
import '../../../app/theme.dart';
import '../../../core/lang.dart';
import '../../../core/location.dart';
import '../../../core/shop_service.dart';
import '../../../shared/models/shop.dart';
import '../../../shared/widgets/common.dart';

/// neshRenderTrending(): grocery and Mart items on offer, biggest discount first.
class TrendingScreen extends StatefulWidget {
  const TrendingScreen({super.key});

  @override
  State<TrendingScreen> createState() => _TrendingScreenState();
}

class _Deal {
  final Shop shop;
  final Map item;
  final double price, mrp;
  _Deal(this.shop, this.item, this.price, this.mrp);
}

class _TrendingScreenState extends State<TrendingScreen> {
  late Future<List<_Deal>> _deals = _load();

  Future<List<_Deal>> _load() async {
    final shops = await ShopService.fetchShops();
    final zones = await Locations.zones().first.timeout(const Duration(seconds: 15));
    final at = Locations.current.value;
    final out = <_Deal>[];
    for (final s in shops) {
      final type = s.raw['businessType'];
      final u = s.raw['shopUnavailable'];
      if (type != 'groceries' && type != 'online_shop') continue;
      if (s.raw['status'] != 'active' || (u != null && u != false && u != '')) continue;
      if (at != null && zones.isNotEmpty && !zones.any((z) => z.shopIds.contains(s.id) && z.contains(at.lat, at.lng))) {
        continue;
      }
      final src = s.raw['items'];
      final list = src is Map ? src.values : (src is List ? src : const []);
      for (final i in list.whereType<Map>()) {
        final price = double.tryParse('${i['price']}') ?? 0;
        final mrp = double.tryParse('${i['offerMrp']}') ?? 0;
        if (price > 0 && mrp > price) out.add(_Deal(s, i, price, mrp));
      }
    }
    out.sort((a, b) => (a.price / a.mrp).compareTo(b.price / b.mrp));
    return out;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const T('Trending')),
        body: FutureBuilder<List<_Deal>>(
          future: _deals,
          builder: (context, snap) {
            if (snap.hasError) {
              return EmptyView('Couldn\u2019t load offers.', onRetry: () => setState(() => _deals = _load()));
            }
            final deals = snap.data;
            if (deals == null) return const Center(child: CircularProgressIndicator());
            if (deals.isEmpty) return const EmptyView('No offers right now. Check back soon!');
            return GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: .68),
              itemCount: deals.length,
              itemBuilder: (_, i) {
                final d = deals[i];
                final url = '${d.item['image'] ?? ''}';
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: SizedBox(
                        width: double.infinity,
                        child: url.startsWith('http')
                            ? Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image))
                            : const Icon(Icons.image),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${((1 - d.price / d.mrp) * 100).round()}% OFF',
                            style: const TextStyle(color: NeshColors.chili, fontWeight: FontWeight.w800)),
                        Text('${d.item['name'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis),
                        Text('\u20B9${d.price.round()}  (MRP \u20B9${d.mrp.round()})'),
                        Text(d.shop.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                      ]),
                    ),
                  ]),
                );
              },
            );
          },
        ),
      );
}
