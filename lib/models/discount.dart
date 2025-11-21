class Discount {
  String id;
  String name;
  String type; // percent or fixed
  double value;
  String description;

  Discount({required this.id, required this.name, this.type = 'percent', this.value = 0.0, this.description = ''});

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'type': type,
        'value': value,
        'description': description,
      };

  factory Discount.fromMap(Map<String, dynamic> m) => Discount(
        id: m['id'] as String,
        name: m['name'] as String,
        type: m['type'] as String? ?? 'percent',
        value: (m['value'] as num?)?.toDouble() ?? 0.0,
        description: m['description'] as String? ?? '',
      );
}
