import '../../core/lang.dart';
import 'package:flutter/material.dart';
import '../../app/theme.dart';
import 'package:google_fonts/google_fonts.dart';

class NeshButton extends StatelessWidget {
  const NeshButton(this.label, {super.key, this.onPressed, this.busy = false});
  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 50,
        child: FilledButton(
          onPressed: busy ? null : onPressed,
          child: busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : T(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      );
}

// .lc-toast
void toast(BuildContext context, String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(28, 0, 28, 90),
      backgroundColor: NeshColors.ink,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      content: T(msg, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Colors.white)),
    ));

// #info-modal-overlay: .loc-sheet with .loc-title and .loc-gps-btn
Widget _modal(BuildContext c, String title, Widget body, List<Widget> buttons) => Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            T(title,
                style: GoogleFonts.fraunces(fontSize: 18, fontWeight: FontWeight.w700, color: NeshColors.ink)),
            const SizedBox(height: 8),
            DefaultTextStyle.merge(
                style: const TextStyle(fontSize: 14, height: 1.5, color: Color(0xFF6B5E3D)), child: body),
            const SizedBox(height: 20),
            Row(children: [
              for (var i = 0; i < buttons.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: buttons[i]),
              ],
            ]),
          ]),
        ),
      ),
    );

Widget _modalButton(String label, VoidCallback onTap, {bool plain = false}) => GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: plain ? NeshColors.fieldBg : NeshColors.leaf,
            border: plain ? Border.all(color: NeshColors.fieldBorder, width: 1.5) : null,
            borderRadius: BorderRadius.circular(12)),
        child: T(label,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: plain ? NeshColors.ink : Colors.white)),
      ),
    );

Future<void> popup(BuildContext context, String title, Widget body) => showDialog(
      context: context,
      barrierColor: const Color(0x8C241F1B),
      builder: (c) => _modal(c, title, body, [_modalButton('OK', () => Navigator.pop(c))]),
    );

Future<bool> confirm(BuildContext context, String title, String message,
        {required String ok, required String cancel}) async =>
    await showDialog<bool>(
      context: context,
      barrierColor: const Color(0x8C241F1B),
      builder: (c) => _modal(c, title, T(message), [
        _modalButton(cancel, () => Navigator.pop(c, false), plain: true),
        _modalButton(ok, () => Navigator.pop(c, true)),
      ]),
    ) ??
    false;

class EmptyView extends StatelessWidget {
  const EmptyView(this.message, {super.key, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          T(message, textAlign: TextAlign.center),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const T('Try again')),
        ]),
      );
}

Widget _photo(String? url, double size) {
  final fallback = Container(
      width: size,
      height: size,
      color: NeshColors.fieldBg,
      child: const Icon(Icons.restaurant));
  return ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: url == null || !url.startsWith('http')
        ? fallback
        : Image.network(url,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback),
  );
}

class ShopCard extends StatelessWidget {
  const ShopCard({super.key, required this.name, this.imageUrl, this.onTap, this.subtitle});
  final String? subtitle;
  final String name;
  final String? imageUrl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          onTap: onTap,
          leading: _photo(imageUrl, 56),
          title: T(name, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: subtitle == null || subtitle!.isEmpty ? null : T(subtitle!),
        ),
      );
}

class FoodCard extends StatelessWidget {
  const FoodCard(
      {super.key,
      required this.name,
      required this.price,
      this.imageUrl,
      this.qty = 0,
      required this.onQty});
  final String name;
  final num price;
  final String? imageUrl;
  final int qty;
  final ValueChanged<int> onQty;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            _photo(imageUrl, 72),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [T(name), T('\u20B9$price')])),
            if (qty == 0)
              OutlinedButton(
                  onPressed: () => onQty(1), child: const T('ADD'))
            else
              Row(children: [
                IconButton(
                    onPressed: () => onQty(qty - 1),
                    icon: const Icon(Icons.remove)),
                T('$qty'),
                IconButton(
                    onPressed: () => onQty(qty + 1),
                    icon: const Icon(Icons.add)),
              ]),
          ]),
        ),
      );
}
