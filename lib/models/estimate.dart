import 'item.dart';

class Estimate {
  String id;
  String number;
  String clientId;
  DateTime date;
  DateTime? validUntil;
  String status; // Draft, Sent, Approved, Rejected
  String notes;
  List<Item> items;

  Estimate({required this.id, required this.number, required this.clientId, DateTime? date, this.validUntil, this.status = 'Draft', this.notes = '', List<Item>? items})
      : date = date ?? DateTime.now(),
        items = items ?? [];

  double get subtotal => items.fold(0.0, (s, it) => s + it.lineTotal);
  double get total => subtotal;

  Map<String, dynamic> toMap() => {
        'id': id,
        'number': number,
        'client_id': clientId,
        'date': date.toIso8601String(),
        'valid_until': validUntil?.toIso8601String(),
        'status': status,
        'notes': notes,
      };

  factory Estimate.fromMap(Map<String, dynamic> m, {List<Item>? items}) => Estimate(
        id: m['id'] as String,
        number: m['number'] as String,
        clientId: m['client_id'] as String,
        date: DateTime.parse(m['date'] as String),
        validUntil: m['valid_until'] != null ? DateTime.parse(m['valid_until'] as String) : null,
        status: m['status'] as String? ?? 'Draft',
        notes: m['notes'] as String? ?? '',
        items: items,
      );
}
