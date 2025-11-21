import 'dart:convert';
import 'item.dart';

class Invoice {
  String id;
  String number;
  String customerId;
  DateTime date;
  DateTime? dueDate;
  String status; // Draft, Sent, Paid, Overdue
  String notes;
  String? taxId;
  String? discountId;
  double paidAmount;
  String taxType; // 'per_item' or 'per_invoice'
  String discountType; // 'percent' or 'fixed'
  List<String> attachments;
  List<Item> items;

  Invoice({required this.id, required this.number, required this.customerId, DateTime? date, this.dueDate, this.status = 'Draft', this.notes = '', this.taxId, this.discountId, this.paidAmount = 0.0, this.taxType = 'per_item', this.discountType = 'percent', List<String>? attachments, List<Item>? items})
      : date = date ?? DateTime.now(),
        attachments = attachments ?? [],
        items = items ?? [];

  double get subtotal => items.fold(0.0, (s, it) => s + it.lineTotal);
  double get tax => subtotal * 0.0; // tax calculation will be handled elsewhere
  double get total => subtotal + tax;
  double get balance => total - paidAmount;

  Map<String, dynamic> toMap() => {
        'id': id,
        'number': number,
        'customer_id': customerId,
        'date': date.toIso8601String(),
        'due_date': dueDate?.toIso8601String(),
        'status': status,
        'notes': notes,
        'tax_id': taxId,
        'discount_id': discountId,
      'paid_amount': paidAmount,
      'tax_type': taxType,
      'discount_type': discountType,
      'attachments': jsonEncode(attachments),
      };

  factory Invoice.fromMap(Map<String, dynamic> m, {List<Item>? items}) => Invoice(
        id: m['id'] as String,
        number: m['number'] as String,
        customerId: m['customer_id'] as String,
        date: DateTime.parse(m['date'] as String),
        dueDate: m['due_date'] != null ? DateTime.parse(m['due_date'] as String) : null,
        status: m['status'] as String? ?? 'Draft',
        notes: m['notes'] as String? ?? '',
        taxId: m['tax_id'] as String?,
        discountId: m['discount_id'] as String?,
      paidAmount: (m['paid_amount'] as num?)?.toDouble() ?? 0.0,
      taxType: m['tax_type'] as String? ?? 'per_item',
      discountType: m['discount_type'] as String? ?? 'percent',
      attachments: m['attachments'] != null ? List<String>.from(jsonDecode(m['attachments'] as String)) : [],
      items: items,
      );
}
