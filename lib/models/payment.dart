class Payment {
  String id;
  String invoiceId;
  double amount;
  String method; // Cash, Bank Transfer, Credit Card, Online, Cheque
  DateTime date;
  String notes;

  Payment({required this.id, required this.invoiceId, required this.amount, required this.method, DateTime? date, this.notes = ''}) : date = date ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'invoice_id': invoiceId,
        'amount': amount,
        'method': method,
        'date': date.toIso8601String(),
        'notes': notes,
      };

  factory Payment.fromMap(Map<String, dynamic> m) => Payment(
        id: m['id'] as String,
        invoiceId: m['invoice_id'] as String,
        amount: (m['amount'] as num).toDouble(),
        method: m['method'] as String,
        date: DateTime.parse(m['date'] as String),
        notes: m['notes'] as String? ?? '',
      );
}
