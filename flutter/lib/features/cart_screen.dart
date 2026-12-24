import 'package:flutter/material.dart';
import '../core/cart.dart';
import '../app/theme.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFFFCF2),
    appBar: AppBar(backgroundColor: NeshColors.marigold, title: const Text('Cart')),
    body: ValueListenableBuilder<List<Map<String, dynamic>>>(valueListenable: Cart.lines,
      builder: (context, lines, _) => lines.isEmpty ? const Center(child: Text('Your cart is empty')) : ListView(
        padding: const EdgeInsets.all(16), children: [
          Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('🛵  Your items', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              for (final line in lines) ListTile(contentPadding: EdgeInsets.zero,
                title: Text('${line['name']}'), subtitle: Text('${line['shopName']} · ₹${line['price']}'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(onPressed: () => Cart.change(line, -1), icon: const Icon(Icons.remove_circle_outline)),
                  Text('${line['qty']}'), IconButton(onPressed: () => Cart.change(line, 1), icon: const Icon(Icons.add_circle_outline)),
                ])),
              const Divider(), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Item total'), Text('₹${Cart.total(lines).toStringAsFixed(2)}')]),
            ])),
          const SizedBox(height: 12),
          const Text('Delivery & other charges are shown at checkout.'),
          const SizedBox(height: 12),
          const Text('Checkout is not connected in this draft.', style: TextStyle(color: Colors.black54)),
        ])));
}
