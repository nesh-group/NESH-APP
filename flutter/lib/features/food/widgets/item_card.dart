import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/cart.dart';
import '../../../shared/models/shop.dart';
import '../screens/item_detail_screen.dart';

const _ink = Color(0xFF2B2410), _leaf = Color(0xFF1BA672), _muted = Color(0xFF6B5E3D);

/// .item-card2 as drawn by renderMenu in index.html
class ItemCard extends StatefulWidget {
  final Shop shop;
  final Map<String, dynamic> item;
  final VoidCallback onTap;
  final bool closed;
  const ItemCard({super.key, required this.shop, required this.item, required this.onTap, this.closed = false});
  @override
  State<ItemCard> createState() => _ItemCardState();
}

class _ItemCardState extends State<ItemCard> {
  String? picked;
  Map<String, dynamic> get item => widget.item;

  @override
  Widget build(BuildContext context) {
    final sizes = [for (final s in item['sizes'] as List) '$s'];
    final size = sizes.isEmpty ? null : (sizes.contains(picked) ? picked! : sizes.first);
    final price = size == null ? livePrice(item) : sizePrice(item, size);
    final mrp = size == null ? liveMrp(item) : null;
    final id = size == null ? '${item['id']}' : '${item['id']}|$size';
    final image = '${item['image']}';
    final rated = (num.tryParse('${item['ratingCount']}') ?? 0) > 0 && item['rating'] != null;
    const fallback = ColoredBox(color: Color(0xFFF6F0DA), child: Icon(Icons.restaurant, color: Color(0xFFC97F00)));
    return GestureDetector(
      onTap: widget.closed ? null : widget.onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFF2E2A6)),
            boxShadow: const [BoxShadow(color: Color(0x142B2410), blurRadius: 14, offset: Offset(0, 4))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(height: 120, width: double.infinity,
            child: Stack(fit: StackFit.expand, children: [
              ColorFiltered(
                colorFilter: widget.closed
                    ? const ColorFilter.mode(Color(0x99777777), BlendMode.saturation)
                    : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                child: image.startsWith('http')
                    ? Image.network(image, fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback)
                    : fallback),
              if (((item['offerMrp'] as num?) ?? 0) > (item['price'] as num) || item['lcSizes'] != null)
                Positioned(left: 6, bottom: 6, child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFF2560C), borderRadius: BorderRadius.circular(999)),
                  child: Text('\u2B50 Trending', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)))),
              Positioned(top: 8, left: 8, child: Container(width: 16, height: 16, alignment: Alignment.center,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(3), border: Border.all(color: _leaf, width: 1.5)),
                child: Container(width: 7, height: 7, decoration: const BoxDecoration(color: _leaf, shape: BoxShape.circle)))),
              Positioned(top: 8, right: 8, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xF21BA672), borderRadius: BorderRadius.circular(6)),
                child: Text(rated ? '\u2605 ${item['rating']} (${item['ratingCount']})' : 'New',
                    style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)))),
            ]))),
          const SizedBox(height: 10),
          Text('${item['name']}'.toUpperCase(),
              style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: .2, color: _ink)),
          if ('${item['desc']}'.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 2), child: Text('${item['desc']}', style: const TextStyle(fontSize: 12, color: _muted))),
          if (lcLive(item))
            Text('\u{1F525} Last Call \u00B7 ${lcLeft(item)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFFDC2626))),
          if (size != null)
            Padding(padding: const EdgeInsets.only(top: 6), child: Wrap(spacing: 6, runSpacing: 6, children: [
              for (final s in sizes)
                GestureDetector(onTap: () => setState(() => picked = s), child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(color: s == size ? const Color(0xFFFFF8DF) : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: s == size ? const Color(0xFFF2B705) : const Color(0xFFDDDDDD))),
                  child: Text(s, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _ink)))),
            ])),
          const Spacer(),
          const SizedBox(height: 10),
          if (mrp != null && mrp > price)
            Text(rs(mrp), style: const TextStyle(fontSize: 12, color: _muted, decoration: TextDecoration.lineThrough)),
          Row(children: [
            Expanded(child: FittedBox(alignment: Alignment.centerLeft, fit: BoxFit.scaleDown,
                child: Text(rs(price), style: GoogleFonts.ibmPlexMono(fontSize: 14, fontWeight: FontWeight.w700, color: _ink)))),
            if (widget.closed) Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(color: const Color(0xFFF1EEE4), borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFCFC7AE), width: 1.5)),
              child: Text('Unavailable', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFF8A7E58))))
            else ValueListenableBuilder<List<Map<String, dynamic>>>(
              valueListenable: Cart.lines,
              builder: (context, lines, _) {
                final qty = Cart.count(lines.where((l) => l['shopId'] == widget.shop.id && l['id'] == id).toList());
                final full = lcFull(item, widget.shop.id, size);
                Future<void> change(int d) => Cart.change({
                      'shopId': widget.shop.id, 'shopName': widget.shop.name, 'id': id,
                      'name': size == null ? '${item['name']}' : '${item['name']} ($size)', 'price': price,
                    }, d);
                Widget tap(String t, VoidCallback? f) => GestureDetector(onTap: f, child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                    child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFFC97F00)))));
                return Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFF2B705), width: 1.5)),
                  child: qty == 0
                      ? Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: tap('ADD', full ? null : () => change(1)))
                      : Row(children: [tap('\u2212', () => change(-1)), tap('$qty', null), tap('+', full ? null : () => change(1))]),
                );
              },
            ),
          ]),
        ]),
      ),
    );
  }
}
