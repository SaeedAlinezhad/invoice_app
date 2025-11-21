import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/invoice.dart';
import '../models/item.dart';
import '../models/customer.dart';
import '../models/payment.dart';
import '../models/discount.dart';
import '../models/tax.dart';
import '../models/estimate.dart';
import '../models/note.dart';
import '../models/payment_schedule.dart';

class DBService {
  static final DBService _instance = DBService._();
  static DBService get instance => _instance;

  DBService._();

  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'invoices.db');
    return await openDatabase(path, version: 3, onCreate: _onCreate, onUpgrade: _onUpgrade);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE customers(
        id TEXT PRIMARY KEY,
        name TEXT,
        company TEXT,
        address TEXT,
        email TEXT,
        phone TEXT,
        tax_id TEXT,
        registration_number TEXT,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE invoices(
        id TEXT PRIMARY KEY,
        number TEXT,
        customer_id TEXT,
        date TEXT,
        due_date TEXT,
        status TEXT,
        notes TEXT,
        tax_id TEXT,
        discount_id TEXT,
        paid_amount REAL,
        tax_type TEXT,
        discount_type TEXT,
        attachments TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE items(
        id TEXT PRIMARY KEY,
        invoice_id TEXT,
        name TEXT,
        description TEXT,
        quantity REAL,
        unit_price REAL,
        tax_id TEXT,
        discount_id TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE payments(
        id TEXT PRIMARY KEY,
        invoice_id TEXT,
        amount REAL,
        method TEXT,
        date TEXT,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE discounts(
        id TEXT PRIMARY KEY,
        name TEXT,
        type TEXT,
        value REAL,
        description TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE taxes(
        id TEXT PRIMARY KEY,
        label TEXT,
        type TEXT,
        rate REAL,
        description TEXT,
        is_default INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE estimates(
        id TEXT PRIMARY KEY,
        number TEXT,
        client_id TEXT,
        date TEXT,
        valid_until TEXT,
        status TEXT,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE notes(
        id TEXT PRIMARY KEY,
        title TEXT,
        body TEXT,
        linked_type TEXT,
        linked_id TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE payment_schedules(
        id TEXT PRIMARY KEY,
        invoice_id TEXT,
        name TEXT,
        amount REAL,
        interval TEXT,
        next_due TEXT,
        status TEXT
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add new tables if upgrading from v1. Also ensure `customers` exists
      // in case older versions didn't include it.
      await db.execute('''
        CREATE TABLE IF NOT EXISTS customers(
          id TEXT PRIMARY KEY,
          name TEXT,
          company TEXT,
          address TEXT,
          email TEXT,
          phone TEXT,
          tax_id TEXT,
          registration_number TEXT,
          notes TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS payments(
          id TEXT PRIMARY KEY,
          invoice_id TEXT,
          amount REAL,
          method TEXT,
          date TEXT,
          notes TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS discounts(
          id TEXT PRIMARY KEY,
          name TEXT,
          type TEXT,
          value REAL,
          description TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS taxes(
          id TEXT PRIMARY KEY,
          label TEXT,
          type TEXT,
          rate REAL,
          description TEXT,
          is_default INTEGER
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS estimates(
          id TEXT PRIMARY KEY,
          number TEXT,
          client_id TEXT,
          date TEXT,
          valid_until TEXT,
          status TEXT,
          notes TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS notes(
          id TEXT PRIMARY KEY,
          title TEXT,
          body TEXT,
          linked_type TEXT,
          linked_id TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS payment_schedules(
          id TEXT PRIMARY KEY,
          invoice_id TEXT,
          name TEXT,
          amount REAL,
          interval TEXT,
          next_due TEXT,
          status TEXT
        )
      ''');
    }
    if (oldVersion < 3) {
      // add new columns for invoices and items
      try {
        await db.execute('ALTER TABLE invoices ADD COLUMN tax_type TEXT');
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE invoices ADD COLUMN discount_type TEXT');
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE invoices ADD COLUMN attachments TEXT');
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE items ADD COLUMN name TEXT');
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE items ADD COLUMN tax_id TEXT');
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE items ADD COLUMN discount_id TEXT');
      } catch (_) {}
    }
  }

  Future<void> insertCustomer(Customer c) async {
    final d = await db;
    await d.insert('customers', c.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Customer>> getCustomers() async {
    final d = await db;
    final res = await d.query('customers');
    return res.map((r) => Customer.fromMap(r)).toList();
  }

  Future<void> insertInvoice(Invoice inv) async {
    final d = await db;
    await d.insert('invoices', inv.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    for (final it in inv.items) {
      await d.insert('items', it.toMap(inv.id), conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> insertPayment(Payment p) async {
    final d = await db;
    await d.insert('payments', p.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    // update invoice paid_amount
    final invRes = await d.query('invoices', where: 'id=?', whereArgs: [p.invoiceId]);
    if (invRes.isNotEmpty) {
      final inv = invRes.first;
      final paid = (inv['paid_amount'] as num?)?.toDouble() ?? 0.0;
      final newPaid = paid + p.amount;
      await d.update('invoices', {'paid_amount': newPaid}, where: 'id=?', whereArgs: [p.invoiceId]);
    }
  }

  Future<List<Payment>> getPayments() async {
    final d = await db;
    final res = await d.query('payments', orderBy: 'date DESC');
    return res.map((r) => Payment.fromMap(r)).toList();
  }

  Future<void> insertDiscount(Discount dsc) async {
    final d = await db;
    await d.insert('discounts', dsc.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Discount>> getDiscounts() async {
    final d = await db;
    final res = await d.query('discounts');
    return res.map((r) => Discount.fromMap(r)).toList();
  }

  Future<void> insertTax(Tax t) async {
    final d = await db;
    await d.insert('taxes', t.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Tax>> getTaxes() async {
    final d = await db;
    final res = await d.query('taxes');
    return res.map((r) => Tax.fromMap(r)).toList();
  }

  Future<void> insertEstimate(Estimate e) async {
    final d = await db;
    await d.insert('estimates', e.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Estimate>> getEstimates() async {
    final d = await db;
    final res = await d.query('estimates', orderBy: 'date DESC');
    return res.map((r) => Estimate.fromMap(r)).toList();
  }

  Future<void> insertNote(NoteModel n) async {
    final d = await db;
    await d.insert('notes', n.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<NoteModel>> getNotes() async {
    final d = await db;
    final res = await d.query('notes');
    return res.map((r) => NoteModel.fromMap(r)).toList();
  }

  Future<void> insertPaymentSchedule(PaymentSchedule s) async {
    final d = await db;
    await d.insert('payment_schedules', s.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<PaymentSchedule>> getPaymentSchedules() async {
    final d = await db;
    final res = await d.query('payment_schedules', orderBy: 'next_due ASC');
    return res.map((r) => PaymentSchedule.fromMap(r)).toList();
  }

  Future<List<Invoice>> getInvoices() async {
    final d = await db;
    final res = await d.query('invoices', orderBy: 'date DESC');
    List<Invoice> out = [];
    for (final row in res) {
      final itemsRes = await d.query('items', where: 'invoice_id=?', whereArgs: [row['id']]);
      final items = itemsRes.map((r) => Item.fromMap(r)).toList();
      out.add(Invoice.fromMap(row, items: items));
    }
    return out;
  }

  Future<void> deleteInvoice(String id) async {
    final d = await db;
    await d.delete('items', where: 'invoice_id=?', whereArgs: [id]);
    await d.delete('invoices', where: 'id=?', whereArgs: [id]);
  }
}
