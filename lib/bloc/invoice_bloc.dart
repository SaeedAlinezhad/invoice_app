import 'package:bloc/bloc.dart';
import '../services/db_service.dart';
import 'invoice_event.dart';
import 'invoice_state.dart';

class InvoiceBloc extends Bloc<InvoiceEvent, InvoiceState> {
  final DBService _db = DBService.instance;

  InvoiceBloc() : super(InvoiceState(loading: true)) {
    on<LoadAllEvent>(_onLoadAll);
    on<AddInvoiceEvent>(_onAddInvoice);
    on<DeleteInvoiceEvent>(_onDeleteInvoice);
    on<AddCustomerEvent>(_onAddCustomer);
  }

  Future<void> _onLoadAll(LoadAllEvent e, Emitter<InvoiceState> emit) async {
    emit(state.copyWith(loading: true));
    try {
      final customers = await _db.getCustomers();
      final invoices = await _db.getInvoices();
      final taxes = await _db.getTaxes();
      final discounts = await _db.getDiscounts();
      emit(state.copyWith(customers: customers, invoices: invoices, taxes: taxes, discounts: discounts, loading: false));
    } catch (ex) {
      emit(state.copyWith(loading: false, error: ex.toString()));
    }
  }

  Future<void> _onAddInvoice(AddInvoiceEvent e, Emitter<InvoiceState> emit) async {
    try {
      await _db.insertInvoice(e.invoice);
      final invoices = await _db.getInvoices();
      emit(state.copyWith(invoices: invoices));
    } catch (ex) {
      emit(state.copyWith(error: ex.toString()));
    }
  }

  Future<void> _onDeleteInvoice(DeleteInvoiceEvent e, Emitter<InvoiceState> emit) async {
    try {
      await _db.deleteInvoice(e.id);
      final invoices = await _db.getInvoices();
      emit(state.copyWith(invoices: invoices));
    } catch (ex) {
      emit(state.copyWith(error: ex.toString()));
    }
  }

  Future<void> _onAddCustomer(AddCustomerEvent e, Emitter<InvoiceState> emit) async {
    try {
      await _db.insertCustomer(e.customer);
      final customers = await _db.getCustomers();
      emit(state.copyWith(customers: customers));
    } catch (ex) {
      emit(state.copyWith(error: ex.toString()));
    }
  }
}
