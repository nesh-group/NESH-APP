import 'dart:async';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app/theme.dart';
import '../../../core/cart.dart';
import '../../../shared/models/shop.dart';

bool lcLive(Map i) => i['lcEnds'] != null && (i['lcQty'] as num) > 0 &&
    (i['lcEnds'] as num) > DateTime.now().millisecondsSinceEpoch;
double livePrice(Map i) => ((i['lcEnds'] != null && !lcLive(i) ? i['normPrice'] : i['price']) as num? ?? 0).toDouble();
double? liveMrp(Map i) => ((i['lcEnds'] != null && !lcLive(i) ? i['normMrp'] : i['offerMrp']) as num?)?.toDouble();
String rs(num p) => '\u20B9${p == p.roundToDouble() ? p.toInt() : p.toStringAsFixed(2)}';
String lcLeft(Map i) {
  var s = ((i['lcEnds'] as num) - DateTime.now().millisecondsSinceEpoch) ~/ 1000;
  if (s < 0) s = 0;
  String two(int n) => '$n'.padLeft(2, '0');
  return '${s >= 3600 ? '${s ~/ 3600}:' : ''}${two(s % 3600 ~/ 60)}:${two(s % 60)}';
}

double sizePrice(Map i, String s) {
  final l = i['lcSizes']?[s];
  return ((l != null && !lcLive(i) ? l['normPrice'] : i['sizePrices'][s]) as num).toDouble();
}
// Last Call quantity is counted in units (Quarter 1, Half 2, Full 4)
bool lcFull(Map i, String shopId, String? size) {
  if (!lcLive(i) || (size != null && i['lcSizes']?[size] == null)) return false;
  var used = 0.0;
  for (final l in Cart.lines.value.where((l) => l['shopId'] == shopId)) {
    final p = '${l['id']}'.split('|');
    if (p.first != '${i['id']}') continue;
    used += (l['qty'] as num) * (p.length > 1 ? (i['lcSizes']?[p[1]]?['units'] ?? 0) as num : 1);
  }
  return used + (size == null ? 1 : i['lcSizes'][size]['units'] as num) > (i['lcQty'] as num);
}

class ItemDetailScreen extends StatefulWidget {
  final Shop shop;
  final Map<String, dynamic> item;
  const ItemDetailScreen({super.key, required this.shop, required this.item});
  @override
  State<ItemDetailScreen> createState() => _ItemDetailState();
}

class _ItemDetailState extends State<ItemDetailScreen> {
  Timer? timer;
  String? size;
  Map<String, dynamic> get item => widget.item;
  @override
  void initState() {
    super.initState();
    final sizes = item['sizes'] as List;
    if (sizes.isNotEmpty) size = '${sizes.first}';
    if (item['lcEnds'] != null) timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }
  @override
  void dispose() { timer?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final price = size == null ? livePrice(item) : sizePrice(item, size!);
    final mrp = size == null ? liveMrp(item) : (lcLive(item) ? (item['lcSizes']?[size]?['normPrice'] as num?)?.toDouble() : null);
    final id = size == null ? '${item['id']}' : '${item['id']}|$size';
    final logo = '${widget.shop.raw['logo'] ?? widget.shop.raw['image'] ?? ''}';
    final image = '${item['image']}';
    return Scaffold(
      backgroundColor: const Color(0xFFFAF8F2),
      body: SafeArea(child: ListView(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 12), child: Row(children: [
          IconButton.filled(style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: NeshColors.ink),
            onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back)),
          const Spacer(),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFF2B705), foregroundColor: NeshColors.ink),
            icon: const Icon(Icons.share, size: 18), label: const Text('Share'),
            onPressed: () => Share.share('${item['name']} - ${widget.shop.name} on NESH\nhttps://share.neshapp.in/?shop=${Uri.encodeQueryComponent(widget.shop.id)}&item=${Uri.encodeQueryComponent('${item['id']}')}')),
        ])),
        if (image.startsWith('http'))
          Image.network(image, height: 260, width: double.infinity, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink()),
        Padding(padding: const EdgeInsets.fromLTRB(32, 22, 32, 110), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(color: const Color(0x14E6AA14), borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFD69E00), width: 1.5)),
          child: ListTile(
            leading: CircleAvatar(radius: 20, backgroundImage: logo.startsWith('http') ? NetworkImage(logo) : null),
            title: Text(widget.shop.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pop(context))),
        Text('${item['name']}', style: GoogleFonts.poppins(fontSize: 21, fontWeight: FontWeight.w800, height: 1.3, color: NeshColors.ink)),
        Text((num.tryParse('${item['ratingCount']}') ?? 0) > 0 && item['rating'] != null
            ? '\u2605 ${item['rating']} (${item['ratingCount']})' : 'New'),
        if ('${item['desc']}'.isNotEmpty) Text('${item['desc']}'),
        const SizedBox(height: 12),
        Row(children: [
          Text(rs(price), style: GoogleFonts.ibmPlexMono(fontSize: 22, fontWeight: FontWeight.w700, color: const Color(0xFFD69E00))),
          if (mrp != null && mrp > price)
            Padding(padding: const EdgeInsets.only(left: 8),
                child: Text(rs(mrp), style: const TextStyle(decoration: TextDecoration.lineThrough))),
          const Spacer(),
          if (lcLive(item))
            Text('\u{1F525} Last Call ${lcLeft(item)}', style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w800)),
        ]),
        if (size != null) ...[
          const Padding(padding: EdgeInsets.only(top: 14, bottom: 6), child: Text('Select portion')),
          Wrap(spacing: 8, children: [
            for (final s in item['sizes'] as List)
              ChoiceChip(label: Text('$s'), selected: size == '$s',
                  selectedColor: NeshColors.fieldBg,
                  onSelected: (_) => setState(() => size = '$s')),
          ]),
        ],
        const SizedBox(height: 18),
        ValueListenableBuilder<List<Map<String, dynamic>>>(
          valueListenable: Cart.lines,
          builder: (context, lines, _) {
            final qty = Cart.count(lines.where((l) => l['shopId'] == widget.shop.id && l['id'] == id).toList());
            Future<void> change(int d) => Cart.change({
                  'shopId': widget.shop.id, 'shopName': widget.shop.name, 'id': id,
                  'name': size == null ? '${item['name']}' : '${item['name']} ($size)',
                  'price': price,
                }, d);
            final full = lcFull(item, widget.shop.id, size);
            if (qty == 0) return FilledButton(onPressed: full ? null : () => change(1), child: const Text('Add +'));
            return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton.filledTonal(onPressed: () => change(-1), icon: const Icon(Icons.remove)),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text('$qty', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
              IconButton.filledTonal(onPressed: full ? null : () => change(1), icon: const Icon(Icons.add)),
            ]);
          },
        ),
        ])),
      ])),
    );
  }
}
