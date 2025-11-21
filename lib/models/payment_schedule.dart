class PaymentSchedule {
  String id;
  String invoiceId;
  String name;
  double amount;
  String interval; // weekly, monthly, quarterly
  DateTime nextDue;
  String status; // Active, Completed

  PaymentSchedule({required this.id, required this.invoiceId, required this.name, required this.amount, required this.interval, DateTime? nextDue, this.status = 'Active'}) : nextDue = nextDue ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'invoice_id': invoiceId,
        'name': name,
        'amount': amount,
        'interval': interval,
        'next_due': nextDue.toIso8601String(),
        'status': status,
      };

  factory PaymentSchedule.fromMap(Map<String, dynamic> m) => PaymentSchedule(
        id: m['id'] as String,
        invoiceId: m['invoice_id'] as String,
        name: m['name'] as String,
        amount: (m['amount'] as num).toDouble(),
        interval: m['interval'] as String,
        nextDue: DateTime.parse(m['next_due'] as String),
        status: m['status'] as String? ?? 'Active',
      );
}
