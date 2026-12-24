// Menu / product item as index.html reads it
class Item {
  final String id, name, desc, unit, image;
  final num price;
  final Map<String, dynamic> raw; // sizes, offers, Last Call: mapped with their screens

  Item(this.id, this.raw)
      : name = '${raw['name'] ?? ''}',
        desc = '${raw['desc'] ?? ''}',
        unit = '${raw['unit'] ?? ''}',
        image = '${raw['image'] ?? ''}',
        price = num.tryParse('${raw['price']}') ?? 0;
}
