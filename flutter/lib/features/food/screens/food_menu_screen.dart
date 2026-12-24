import 'dart:async';
import 'package:flutter/material.dart';
import 'item_detail_screen.dart';
import 'story_screen.dart';
import '../widgets/item_card.dart';
import '../../../app/theme.dart';
import '../../../core/cart.dart';
import '../../cart_screen.dart';
import '../../../shared/models/shop.dart';

// Menu browsing for the selected shop. Ordering is a separate task.
class FoodMenuScreen extends StatefulWidget {
  final Shop shop;
  final bool closed;
  const FoodMenuScreen({super.key, required this.shop, this.closed = false});
  @override
  State<FoodMenuScreen> createState() => _FoodMenuScreenState();
}

class _FoodMenuScreenState extends State<FoodMenuScreen> {
  @override
  void initState() { super.initState(); Cart.load();
    if (items.any(lcLive)) timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }
  Map<String, dynamic> cartLine(Map<String, dynamic> item) => {
    'shopId': widget.shop.id, 'shopName': widget.shop.name, 'id': '${item['id']}',
    'name': '${item['name'] ?? 'Item'}', 'price': price(item),
  };
  bool get grocery => widget.shop.raw['businessType'] == 'groceries';
  String query = '';
  double? maxPrice;
  List<Map<String, dynamic>> get items {
    final source = widget.shop.raw['items'] ?? widget.shop.raw['menu'];
    final result = <Map<String, dynamic>>[];
    if (source is Map) {
      for (final e in source.entries) {
        if (e.value is Map) {
          result.add({...Map<String, dynamic>.from(e.value as Map), 'id': '${e.key}'});
        }
      }
    } else if (source is List) {
      for (var i = 0; i < source.length; i++) {
        final v = source[i];
        if (v is Map) result.add({...Map<String, dynamic>.from(v), 'id': '${v['id'] ?? i}'});
      }
    }
    return result.where((i) => i['unavailable'] != true && i['soldOut'] != true && i['outOfStock'] != true && i['available'] != false).toList();
  }
  // prices are already worked out in Shop, the way index.html does it
  double price(Map<String, dynamic> item) => livePrice(item);
  String money(double p) => p == p.roundToDouble() ? p.toInt().toString() : p.toStringAsFixed(2);
  Future<void> add(Map<String, dynamic> item) async {
    final sizes = item['sizes'] is List ? item['sizes'] as List : const [];
    if (sizes.isEmpty) {
      final have = Cart.count(Cart.lines.value.where((l) => l['shopId'] == widget.shop.id && l['id'] == '${item['id']}').toList());
      if (lcLive(item) && have >= (item['lcQty'] as num)) return;
      return Cart.change(cartLine(item), 1);
    }
    final size = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final s in sizes)
            ListTile(
              title: Text('$s'),
              trailing: Text('\u20B9${money(sizePrice(item, '$s'))}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              onTap: () => Navigator.pop(c, '$s'),
            ),
        ]),
      ),
    );
    if (size == null || lcFull(item, widget.shop.id, size)) return;
    await Cart.change({
      ...cartLine(item),
      'id': '${item['id']}|$size',
      'name': '${item['name']} ($size)',
      'price': sizePrice(item, size),
    }, 1);
  }

  Widget photo(dynamic url, {double? height, double? width}) {
    final fallback = Container(height: height, width: width, color: NeshColors.fieldBg,
      child: const Icon(Icons.restaurant, color: NeshColors.chili));
    if (url is! String || !url.startsWith('http')) return fallback;
    return Image.network(url, height: height, width: width, fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback);
  }
  Timer? timer;
  void detail(Map<String, dynamic> item) => widget.closed ? null : Navigator.push(context,
      MaterialPageRoute(builder: (_) => ItemDetailScreen(shop: widget.shop, item: item)));
  Future<void> filter() async {
    final ctrl = TextEditingController(text: maxPrice?.toStringAsFixed(0) ?? '');
    final result = await showDialog<double>(context: context, builder: (c) => AlertDialog(
      title: const Text('Price filter'), content: TextField(controller: ctrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Maximum price')),
      actions: [TextButton(onPressed: () => Navigator.pop(c, -1.0), child: const Text('Clear')),
        TextButton(onPressed: () => Navigator.pop(c, double.tryParse(ctrl.text) ?? -1), child: const Text('Show items'))]));
    ctrl.dispose();
    if (mounted && result != null) setState(() => maxPrice = result < 0 ? null : result);
  }
  @override
  Widget build(BuildContext context) {
    final list = items.where((i) => '${i['name'] ?? ''} ${i['desc'] ?? ''}'.toLowerCase().contains(query) && (maxPrice == null || price(i) <= maxPrice!)).toList();
    return Scaffold(backgroundColor: grocery ? const Color(0xFFF6F5F0) : const Color(0xFFFAF8F2),
      body: SafeArea(child: Column(children: [
        Container(padding: const EdgeInsets.fromLTRB(24, 38, 12, 26),
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF8DF), Color(0xFFFAF8F2)]),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
            boxShadow: [BoxShadow(color: Color(0x0F2B2410), blurRadius: 16, offset: Offset(0, 6))]),
          child: Row(children: [
            IconButton.filled(style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: NeshColors.ink),
              onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back)),
            const SizedBox(width: 14),
            StoryRing(shopId: widget.shop.id, title: widget.shop.name,
              onItem: (id) { for (final x in items) { if (x['id'] == id) { detail(x); break; } } }),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.shop.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: NeshColors.ink)),
              Text('${widget.shop.raw['cuisine'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B5E3D))),
            ])),
            IconButton(icon: const Icon(Icons.tune), onPressed: filter),
          ])),
        if (grocery) const Padding(padding: EdgeInsets.only(top: 10), child: Text('🌿 Farm fresh · 💰 Best prices · ⚖️ Exact weight', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF6B5E3D)))),
        Padding(padding: const EdgeInsets.all(12), child: TextField(onChanged: (s) => setState(() => query = s.trim().toLowerCase()),
          decoration: InputDecoration(hintText: 'Search items in this menu', prefixIcon: const Icon(Icons.search), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFF7D56A), width: 1.5))))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6), child: Align(alignment: Alignment.centerLeft, child: Text('Items (${list.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)))),
        Expanded(child: list.isEmpty ? const Center(child: Text('No items match your search')) : ListView.builder(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 110), itemCount: (list.length + 1) ~/ 2,
          itemBuilder: (c, r) {
            Widget card(int n) => n < list.length
                ? ItemCard(key: ValueKey(list[n]['id']), shop: widget.shop, item: list[n], closed: widget.closed, onTap: () => detail(list[n]))
                : const SizedBox.shrink();
            return Padding(padding: const EdgeInsets.only(bottom: 16), child: IntrinsicHeight(child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [Expanded(child: card(r * 2)), const SizedBox(width: 14), Expanded(child: card(r * 2 + 1))])));
          })),
        ValueListenableBuilder<List<Map<String, dynamic>>>(valueListenable: Cart.lines,
          builder: (context, lines, _) => Cart.count(lines) == 0 ? const SizedBox.shrink() : SafeArea(
            top: false, child: Padding(padding: const EdgeInsets.all(10), child: SizedBox(width: double.infinity,
              child: FilledButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen())),
                child: Text('Cart  ·  ${Cart.count(lines)} items  ·  ₹${Cart.total(lines).toStringAsFixed(2)}')))))),
      ])));
  }
}
