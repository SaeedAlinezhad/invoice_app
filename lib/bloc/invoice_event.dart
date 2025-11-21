import '../models/invoice.dart';
import '../models/customer.dart';

abstract class InvoiceEvent {}

class LoadAllEvent extends InvoiceEvent {}

class AddInvoiceEvent extends InvoiceEvent {
  final Invoice invoice;
  AddInvoiceEvent(this.invoice);
}

class DeleteInvoiceEvent extends InvoiceEvent {
  final String id;
  DeleteInvoiceEvent(this.id);
}

class AddCustomerEvent extends InvoiceEvent {
  final Customer customer;
  AddCustomerEvent(this.customer);
}
