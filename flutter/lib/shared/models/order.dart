// restaurants/{shopId}/orders/{key} and groceryOrderQueue/{key}
num _num(Object? v) => num.tryParse('$v') ?? 0;

class OrderLine {
  final String name, desc, unit;
  final num price, qty;

  OrderLine(Map raw)
      : name = '${raw['name'] ?? ''}',
        desc = '${raw['desc'] ?? ''}',
        unit = '${raw['unit'] ?? ''}',
        price = _num(raw['price']),
        qty = _num(raw['qty']);
}

class Order {
  final String key, orderNumber, status, customerName, customerPhone, paymentMethod;
  final int createdAt;
  final num total, deliveryFee, platformFee;
  final List<OrderLine> items;
  final Map raw; // coupon, tip, rain surge, GST, airport fields

  Order(this.key, this.raw)
      : orderNumber = '${raw['orderNumber'] ?? ''}',
        status = '${raw['status'] ?? ''}',
        customerName = '${raw['customerName'] ?? ''}',
        customerPhone = '${raw['customerPhone'] ?? ''}',
        paymentMethod = '${raw['paymentMethod'] ?? ''}',
        createdAt = _num(raw['createdAt']).toInt(),
        total = _num(raw['total']),
        deliveryFee = _num(raw['deliveryFee']),
        platformFee = _num(raw['platformFee']),
        items = [
          // Firebase gives a list, or a map when keys have gaps
          for (final i in (raw['items'] is Map ? (raw['items'] as Map).values : raw['items'] as List? ?? const []))
            if (i is Map) OrderLine(i)
        ];
}
