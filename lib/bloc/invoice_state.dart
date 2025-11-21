import '../models/invoice.dart';
import '../models/customer.dart';
import '../models/tax.dart';
import '../models/discount.dart';

class InvoiceState {
  final List<Invoice> invoices;
  final List<Customer> customers;
  final List<Tax> taxes;
  final List<Discount> discounts;
  final bool loading;
  final String? error;

  InvoiceState({List<Invoice>? invoices, List<Customer>? customers, List<Tax>? taxes, List<Discount>? discounts, this.loading = false, this.error})
      : invoices = invoices ?? [],
        customers = customers ?? [],
        taxes = taxes ?? [],
        discounts = discounts ?? [];

  InvoiceState copyWith({List<Invoice>? invoices, List<Customer>? customers, List<Tax>? taxes, List<Discount>? discounts, bool? loading, String? error}) {
    return InvoiceState(
      invoices: invoices ?? this.invoices,
      customers: customers ?? this.customers,
      taxes: taxes ?? this.taxes,
      discounts: discounts ?? this.discounts,
      loading: loading ?? this.loading,
      error: error,
    );
  }
}
