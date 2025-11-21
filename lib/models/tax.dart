class Tax {
  String id;
  String label;
  String type; // percent or fixed
  double rate;
  String description;
  bool isDefault;

  Tax({required this.id, required this.label, this.type = 'percent', this.rate = 0.0, this.description = '', this.isDefault = false});

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'type': type,
        'rate': rate,
        'description': description,
        'is_default': isDefault ? 1 : 0,
      };

  factory Tax.fromMap(Map<String, dynamic> m) => Tax(
        id: m['id'] as String,
        label: m['label'] as String,
        type: m['type'] as String? ?? 'percent',
        rate: (m['rate'] as num?)?.toDouble() ?? 0.0,
        description: m['description'] as String? ?? '',
        isDefault: (m['is_default'] as int?) == 1,
      );
}
