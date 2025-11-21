class Item {
  String id;
  String name;
  String? description;
  double quantity;
  double unitPrice;
  String? taxId;
  String? discountId;

  Item({required this.id, required this.name, this.description, required this.quantity, required this.unitPrice, this.taxId, this.discountId});

  double get lineTotal => quantity * unitPrice;

  Map<String, dynamic> toMap(String invoiceId) => {
        'id': id,
        'invoice_id': invoiceId,
        'name': name,
        'description': description,
        'quantity': quantity,
        'unit_price': unitPrice,
        'tax_id': taxId,
        'discount_id': discountId,
      };

  factory Item.fromMap(Map<String, dynamic> m) => Item(
        id: m['id'] as String,
        name: m['name'] as String? ?? '',
        description: m['description'] as String?,
        quantity: (m['quantity'] as num).toDouble(),
        unitPrice: (m['unit_price'] as num).toDouble(),
        taxId: m['tax_id'] as String?,
        discountId: m['discount_id'] as String?,
      );
}
