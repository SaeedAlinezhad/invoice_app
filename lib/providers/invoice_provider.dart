import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/invoice.dart';
import '../models/customer.dart';
import '../services/db_service.dart';

class InvoiceProvider extends ChangeNotifier {
  final DBService _db = DBService.instance;
  final Uuid _uuid = const Uuid();

  List<Invoice> invoices = [];
  List<Customer> customers = [];

  Future<void> loadAll() async {
    customers = await _db.getCustomers();
    invoices = await _db.getInvoices();
    notifyListeners();
  }

  Future<void> addCustomer(String name, {String address = '', String email = '', String phone = ''}) async {
    final c = Customer(id: _uuid.v4(), name: name, address: address, email: email, phone: phone);
    await _db.insertCustomer(c);
    customers.add(c);
    notifyListeners();
  }

  Future<void> addInvoice(Invoice inv) async {
    await _db.insertInvoice(inv);
    invoices.insert(0, inv);
    notifyListeners();
  }

  Future<void> deleteInvoice(String id) async {
    await _db.deleteInvoice(id);
    invoices.removeWhere((i) => i.id == id);
    notifyListeners();
  }
}
