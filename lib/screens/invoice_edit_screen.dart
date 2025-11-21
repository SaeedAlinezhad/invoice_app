import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import '../models/invoice.dart';
import '../models/item.dart';
import '../models/tax.dart';
import '../models/discount.dart';
import '../services/db_service.dart';
import '../bloc/invoice_event.dart';
import '../bloc/invoice_bloc.dart';
import 'client_edit_screen.dart';

class InvoiceEditScreen extends StatefulWidget {
  const InvoiceEditScreen({super.key, this.initialCustomerId});
  final String? initialCustomerId;

  @override
  State<InvoiceEditScreen> createState() => _InvoiceEditScreenState();
}

class _InvoiceEditScreenState extends State<InvoiceEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _numberCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  DateTime _dateIssued = DateTime.now();
  DateTime? _dueDate;
  String? _selectedCustomerId;
  String? _invoiceTaxId;
  String? _invoiceDiscountId;
  String _taxType = 'per_item';
  String _discountType = 'percent';
  // modes for invoice-level tax/discount: 'pick' (choose existing) or 'custom' (enter ad-hoc value)
  String _invoiceTaxMode = 'pick';
  final _invoiceTaxLabelCtrl = TextEditingController();
  final _invoiceTaxRateCtrl = TextEditingController(text: '0');
  String _invoiceTaxCustomType = 'percent';

  String _invoiceDiscountMode = 'pick';
  final _invoiceDiscountNameCtrl = TextEditingController();
  final _invoiceDiscountValueCtrl = TextEditingController(text: '0');
  String _invoiceDiscountCustomType = 'percent';
  final List<Item> _items = [];
  final List<String> _attachments = [];
  final Uuid _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    _selectedCustomerId = widget.initialCustomerId;
  }

  Map<String, double> _computeTotals(List<Item> items, List<Tax> taxes, List<Discount> discounts) {
    double subtotal = 0.0;
    double taxTotal = 0.0;
    double discountTotal = 0.0;

    for (final it in items) {
      subtotal += it.lineTotal;
      // item-level discount
      if (it.discountId != null && it.discountId!.isNotEmpty) {
        final d = discounts.firstWhere((x) => x.id == it.discountId, orElse: () => Discount(id: '', name: '', value: 0.0));
        if (d.id.isNotEmpty) {
          if (d.type == 'percent') { discountTotal += it.lineTotal * d.value / 100.0; }
          else { discountTotal += d.value; }
        }
      }
      // item-level tax
      if (it.taxId != null && it.taxId!.isNotEmpty) {
        final t = taxes.firstWhere((x) => x.id == it.taxId, orElse: () => Tax(id: '', label: '', rate: 0.0));
        if (t.id.isNotEmpty) {
          if (t.type == 'percent') { taxTotal += it.lineTotal * t.rate / 100.0; }
          else { taxTotal += t.rate; }
        }
      }
    }

    // invoice-level discount
    // invoice-level discount: support custom mode (ad-hoc entered value) or pick-existing
    if (_invoiceDiscountMode == 'custom' && _invoiceDiscountNameCtrl.text.trim().isNotEmpty) {
      final val = double.tryParse(_invoiceDiscountValueCtrl.text) ?? 0.0;
      if (_invoiceDiscountCustomType == 'percent') {
        discountTotal += subtotal * val / 100.0;
      } else {
        discountTotal += val;
      }
    } else {
      if (_discountType == 'percent' && _invoiceDiscountId != null && _invoiceDiscountId!.isNotEmpty) {
        final d = discounts.firstWhere((x) => x.id == _invoiceDiscountId, orElse: () => Discount(id: '', name: '', value: 0.0));
        if (d.id.isNotEmpty) { discountTotal += subtotal * d.value / 100.0; }
      } else if (_discountType == 'fixed' && _invoiceDiscountId != null && _invoiceDiscountId!.isNotEmpty) {
        final d = discounts.firstWhere((x) => x.id == _invoiceDiscountId, orElse: () => Discount(id: '', name: '', value: 0.0));
        if (d.id.isNotEmpty) { discountTotal += d.value; }
      }
    }

    // invoice-level tax (applied on subtotal after discounts)
    if (_taxType == 'per_invoice') {
      if (_invoiceTaxMode == 'custom' && _invoiceTaxLabelCtrl.text.trim().isNotEmpty) {
        final rate = double.tryParse(_invoiceTaxRateCtrl.text) ?? 0.0;
        if (_invoiceTaxCustomType == 'percent') { taxTotal += (subtotal - discountTotal) * rate / 100.0; }
        else { taxTotal += rate; }
      } else if (_invoiceTaxId != null && _invoiceTaxId!.isNotEmpty) {
        final t = taxes.firstWhere((x) => x.id == _invoiceTaxId, orElse: () => Tax(id: '', label: '', rate: 0.0));
        if (t.id.isNotEmpty) {
          if (t.type == 'percent') { taxTotal += (subtotal - discountTotal) * t.rate / 100.0; }
          else { taxTotal += t.rate; }
        }
      }
    }

    double total = subtotal - discountTotal + taxTotal;
    return {'subtotal': subtotal, 'tax': taxTotal, 'discount': discountTotal, 'total': total};
  }

  Future<void> _pickAttachments() async {
    final res = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (res != null && res.files.isNotEmpty) {
      setState(() {
        for (final f in res.files) {
          if (f.path != null) _attachments.add(f.path!);
        }
      });
    }
  }

  Future<void> _showCreateTaxDialog() async {
    final labelCtrl = TextEditingController();
    final rateCtrl = TextEditingController(text: '0');
    String type = 'percent';

    final bloc = context.read<InvoiceBloc>();
    final res = await showDialog<bool>(context: context, builder: (ctx) {
      return AlertDialog(
        title: const Text('Create tax'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: labelCtrl, decoration: const InputDecoration(labelText: 'Label')),
          const SizedBox(height: 8),
          TextField(controller: rateCtrl, decoration: const InputDecoration(labelText: 'Rate'), keyboardType: TextInputType.numberWithOptions(decimal: true)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(initialValue: type, items: const [DropdownMenuItem(value: 'percent', child: Text('Percent')), DropdownMenuItem(value: 'fixed', child: Text('Fixed'))], onChanged: (v) => type = v ?? 'percent', decoration: const InputDecoration(labelText: 'Type'))
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Create'))
        ],
      );
    });

    if (res == true) {
      final t = Tax(id: _uuid.v4(), label: labelCtrl.text.trim(), type: type, rate: double.tryParse(rateCtrl.text) ?? 0.0);
      await DBService.instance.insertTax(t);
      // reload taxes in bloc
      bloc.add(LoadAllEvent());
      if (!mounted) return;
      setState(() {});
    }
  }

  Future<void> _showCreateDiscountDialog() async {
    final nameCtrl = TextEditingController();
    final valueCtrl = TextEditingController(text: '0');
    String type = 'percent';

    final bloc = context.read<InvoiceBloc>();
    final res = await showDialog<bool>(context: context, builder: (ctx) {
      return AlertDialog(
        title: const Text('Create discount'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 8),
          TextField(controller: valueCtrl, decoration: const InputDecoration(labelText: 'Value'), keyboardType: TextInputType.numberWithOptions(decimal: true)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(initialValue: type, items: const [DropdownMenuItem(value: 'percent', child: Text('Percent')), DropdownMenuItem(value: 'fixed', child: Text('Fixed'))], onChanged: (v) => type = v ?? 'percent', decoration: const InputDecoration(labelText: 'Type'))
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Create'))
        ],
      );
    });

    if (res == true) {
      final d = Discount(id: _uuid.v4(), name: nameCtrl.text.trim(), type: type, value: double.tryParse(valueCtrl.text) ?? 0.0);
      await DBService.instance.insertDiscount(d);
      bloc.add(LoadAllEvent());
      if (!mounted) return;
      setState(() {});
    }
  }

  Future<Map<String, dynamic>?> _showItemDialog({Item? existing, List<Tax>? taxes, List<Discount>? discounts}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final qtyCtrl = TextEditingController(text: existing?.quantity.toString() ?? '1');
    final rateCtrl = TextEditingController(text: existing?.unitPrice.toString() ?? '0');
    String? selTax = existing?.taxId;
    String? selDisc = existing?.discountId;

    // local copies so we can refresh inside the dialog
    List<Tax> localTaxes = taxes ?? context.read<InvoiceBloc>().state.taxes;
    List<Discount> localDiscounts = discounts ?? context.read<InvoiceBloc>().state.discounts;

    return showDialog<Map<String, dynamic>>(context: context, builder: (ctx) {
      return StatefulBuilder(builder: (ctx2, setLocalState) {
        return AlertDialog(
          title: Text(existing == null ? 'Add Item' : 'Edit Item'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Item name')),
              TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description')),
              TextField(controller: qtyCtrl, decoration: const InputDecoration(labelText: 'Quantity'), keyboardType: TextInputType.numberWithOptions(decimal: true)),
              TextField(controller: rateCtrl, decoration: const InputDecoration(labelText: 'Rate'), keyboardType: TextInputType.numberWithOptions(decimal: true)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                initialValue: selTax,
                items: [
                  const DropdownMenuItem<String?>(value: '__add_new__', child: Text('➕ Add new...')),
                  const DropdownMenuItem<String?>(value: null, child: Text('No tax')),
                  ...localTaxes.map((t) => DropdownMenuItem<String?>(value: t.id, child: Text(t.label)))
                ],
                onChanged: (v) async {
                  if (v == '__add_new__') {
                    final bloc = context.read<InvoiceBloc>();
                    await _showCreateTaxDialog();
                    // refresh available taxes from bloc into localTaxes
                    final newTaxes = bloc.state.taxes;
                    setLocalState(() {
                      localTaxes = List<Tax>.from(newTaxes);
                      selTax = localTaxes.isNotEmpty ? localTaxes.last.id : null;
                    });
                  } else {
                    setLocalState(() => selTax = v);
                  }
                },
                decoration: const InputDecoration(labelText: 'Tax'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                initialValue: selDisc,
                items: [
                  const DropdownMenuItem<String?>(value: '__add_new__', child: Text('➕ Add new...')),
                  const DropdownMenuItem<String?>(value: null, child: Text('No discount')),
                  ...localDiscounts.map((d) => DropdownMenuItem<String?>(value: d.id, child: Text(d.name)))
                ],
                onChanged: (v) async {
                  if (v == '__add_new__') {
                    final bloc = context.read<InvoiceBloc>();
                    await _showCreateDiscountDialog();
                    final newDiscounts = bloc.state.discounts;
                    setLocalState(() {
                      localDiscounts = List<Discount>.from(newDiscounts);
                      selDisc = localDiscounts.isNotEmpty ? localDiscounts.last.id : null;
                    });
                  } else {
                    setLocalState(() => selDisc = v);
                  }
                },
                decoration: const InputDecoration(labelText: 'Discount'),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, {'name': nameCtrl.text, 'desc': descCtrl.text, 'qty': qtyCtrl.text, 'rate': rateCtrl.text, 'tax': selTax, 'discount': selDisc}), child: const Text('Save')),
          ],
        );
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<InvoiceBloc>().state;
    final taxes = state.taxes;
    final discounts = state.discounts;
    final customers = state.customers;

    final totals = _computeTotals(_items, taxes, discounts);

    return Scaffold(
      appBar: AppBar(title: const Text('Create Invoice')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Form(
          key: _formKey,
          child: Column(children: [
            Expanded(
              child: ListView(children: [
                Row(children: [
                  Expanded(child: TextFormField(controller: _numberCtrl, decoration: const InputDecoration(labelText: 'Invoice number'), validator: (v) => (v == null || v.isEmpty) ? 'Required' : null)),
                  const SizedBox(width: 8),
                  Expanded(child: InkWell(onTap: () async { final d = await showDatePicker(context: context, initialDate: _dateIssued, firstDate: DateTime(2000), lastDate: DateTime(2100)); if (d != null) { setState(() => _dateIssued = d); } }, child: InputDecorator(decoration: const InputDecoration(labelText: 'Date issued'), child: Text(DateFormat.yMd().format(_dateIssued))))),
                ]),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  initialValue: _selectedCustomerId,
                  items: [
                    ...customers.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))),
                    const DropdownMenuItem(value: '__add_new__', child: Text('➕ Add new client...'))
                  ],
                  onChanged: (v) async {
                    if (v == '__add_new__') {
                      final created = await Navigator.push(context, MaterialPageRoute(builder: (_) => const ClientEditScreen()));
                      if (created != null) {
                        setState(() {
                          _selectedCustomerId = (created as dynamic).id as String?;
                        });
                      }
                    } else {
                      setState(() => _selectedCustomerId = v);
                    }
                  },
                  decoration: const InputDecoration(labelText: 'Client'),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: DropdownButtonFormField<String>(initialValue: _taxType, items: const [DropdownMenuItem(value: 'per_item', child: Text('Per-item tax')), DropdownMenuItem(value: 'per_invoice', child: Text('Per-invoice tax'))], onChanged: (v) => setState(() => _taxType = v ?? 'per_item'), decoration: const InputDecoration(labelText: 'Tax Type'))),
                  const SizedBox(width: 8),
                  Expanded(child: DropdownButtonFormField<String>(initialValue: _discountType, items: const [DropdownMenuItem(value: 'percent', child: Text('Percent discount')), DropdownMenuItem(value: 'fixed', child: Text('Fixed discount'))], onChanged: (v) => setState(() => _discountType = v ?? 'percent'), decoration: const InputDecoration(labelText: 'Discount Type'))),
                ]),
                const SizedBox(height: 8),
                if (_taxType == 'per_invoice') Column(children: [
                  DropdownButtonFormField<String>(
                    value: _invoiceTaxMode,
                    items: const [
                      DropdownMenuItem(value: 'pick', child: Text('Pick existing tax')),
                      DropdownMenuItem(value: 'custom', child: Text('Enter custom tax')),
                    ],
                    onChanged: (v) => setState(() => _invoiceTaxMode = v ?? 'pick'),
                    decoration: const InputDecoration(labelText: 'Tax input mode'),
                  ),
                  const SizedBox(height: 8),
                  if (_invoiceTaxMode == 'pick') Row(children: [
                    Expanded(child: DropdownButtonFormField<String?>(
                      initialValue: _invoiceTaxId,
                      items: [
                        const DropdownMenuItem<String?>(value: '__add_new__', child: Text('➕ Add new...')),
                        const DropdownMenuItem<String?>(value: null, child: Text('No tax')),
                        ...taxes.map((t) => DropdownMenuItem<String?>(value: t.id, child: Text(t.label)))
                      ],
                      onChanged: (v) async {
                        if (v == '__add_new__') {
                          final bloc = context.read<InvoiceBloc>();
                          await _showCreateTaxDialog();
                          final newTaxes = bloc.state.taxes;
                          setState(() => _invoiceTaxId = newTaxes.isNotEmpty ? newTaxes.last.id : null);
                        } else {
                          setState(() => _invoiceTaxId = v);
                        }
                      },
                      decoration: const InputDecoration(labelText: 'Invoice tax'),
                    )),
                    const SizedBox(width: 8),
                    IconButton(icon: const Icon(Icons.add), tooltip: 'Add tax', onPressed: _showCreateTaxDialog)
                  ]),
                  if (_invoiceTaxMode == 'custom') Column(children: [
                    TextFormField(controller: _invoiceTaxLabelCtrl, decoration: const InputDecoration(labelText: 'Custom tax label')),
                    const SizedBox(height: 8),
                    TextFormField(controller: _invoiceTaxRateCtrl, decoration: const InputDecoration(labelText: 'Rate'), keyboardType: TextInputType.numberWithOptions(decimal: true)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(initialValue: _invoiceTaxCustomType, items: const [DropdownMenuItem(value: 'percent', child: Text('Percent')), DropdownMenuItem(value: 'fixed', child: Text('Fixed'))], onChanged: (v) => setState(() => _invoiceTaxCustomType = v ?? 'percent'), decoration: const InputDecoration(labelText: 'Type')),
                  ])
                ]),
                Column(children: [
                  DropdownButtonFormField<String>(
                    value: _invoiceDiscountMode,
                    items: const [
                      DropdownMenuItem(value: 'pick', child: Text('Pick existing discount')),
                      DropdownMenuItem(value: 'custom', child: Text('Enter custom discount')),
                    ],
                    onChanged: (v) => setState(() => _invoiceDiscountMode = v ?? 'pick'),
                    decoration: const InputDecoration(labelText: 'Discount input mode'),
                  ),
                  const SizedBox(height: 8),
                  if (_invoiceDiscountMode == 'pick') Row(children: [
                    Expanded(child: DropdownButtonFormField<String?>(
                      initialValue: _invoiceDiscountId,
                      items: [
                        const DropdownMenuItem<String?>(value: '__add_new__', child: Text('➕ Add new...')),
                        const DropdownMenuItem<String?>(value: null, child: Text('No discount')),
                        ...discounts.map((d) => DropdownMenuItem<String?>(value: d.id, child: Text(d.name)))
                      ],
                      onChanged: (v) async {
                        if (v == '__add_new__') {
                          final bloc = context.read<InvoiceBloc>();
                          await _showCreateDiscountDialog();
                          final newDiscounts = bloc.state.discounts;
                          setState(() => _invoiceDiscountId = newDiscounts.isNotEmpty ? newDiscounts.last.id : null);
                        } else {
                          setState(() => _invoiceDiscountId = v);
                        }
                      },
                      decoration: const InputDecoration(labelText: 'Invoice discount'),
                    )),
                    const SizedBox(width: 8),
                    IconButton(icon: const Icon(Icons.add), tooltip: 'Add discount', onPressed: _showCreateDiscountDialog)
                  ]),
                  if (_invoiceDiscountMode == 'custom') Column(children: [
                    TextFormField(controller: _invoiceDiscountNameCtrl, decoration: const InputDecoration(labelText: 'Custom discount name')),
                    const SizedBox(height: 8),
                    TextFormField(controller: _invoiceDiscountValueCtrl, decoration: const InputDecoration(labelText: 'Value'), keyboardType: TextInputType.numberWithOptions(decimal: true)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(initialValue: _invoiceDiscountCustomType, items: const [DropdownMenuItem(value: 'percent', child: Text('Percent')), DropdownMenuItem(value: 'fixed', child: Text('Fixed'))], onChanged: (v) => setState(() => _invoiceDiscountCustomType = v ?? 'percent'), decoration: const InputDecoration(labelText: 'Type')),
                  ])
                ]),
                const SizedBox(height: 12),
                const Text('Items', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ..._items.map((it) {
                  final taxLabel = it.taxId != null ? (taxes.firstWhere((t) => t.id == it.taxId, orElse: () => Tax(id: '', label: '', rate: 0.0)).label) : '—';
                  final discLabel = it.discountId != null ? (discounts.firstWhere((d) => d.id == it.discountId, orElse: () => Discount(id: '', name: '', value: 0.0)).name) : '—';
                  return Card(
                    child: ListTile(
                      title: Text(it.name),
                      subtitle: Text('${it.quantity} × ${it.unitPrice} • Tax: $taxLabel • Disc: $discLabel'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () async {
                              final res = await _showItemDialog(existing: it, taxes: taxes, discounts: discounts);
                              if (res != null) {
                                setState(() {
                                  it.name = res['name'] ?? it.name;
                                  it.description = res['desc'];
                                  it.quantity = double.tryParse(res['qty'] ?? '') ?? it.quantity;
                                  it.unitPrice = double.tryParse(res['rate'] ?? '') ?? it.unitPrice;
                                  it.taxId = res['tax'];
                                  it.discountId = res['discount'];
                                });
                              }
                            },
                          ),
                          IconButton(icon: const Icon(Icons.delete), onPressed: () => setState(() => _items.remove(it)))
                        ],
                      ),
                    ),
                  );
                }),
                TextButton.icon(onPressed: () async { final res = await _showItemDialog(taxes: taxes, discounts: discounts); if (res != null) { setState(() { _items.add(Item(id: _uuid.v4(), name: res['name'] ?? '', description: res['desc'], quantity: double.tryParse(res['qty'] ?? '') ?? 1.0, unitPrice: double.tryParse(res['rate'] ?? '') ?? 0.0, taxId: res['tax'], discountId: res['discount'])); }); } }, icon: const Icon(Icons.add), label: const Text('Add item')),
                const SizedBox(height: 12),
                const Text('Attachments', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  for (final a in _attachments) Chip(label: Text(a.split('/').last), onDeleted: () => setState(() => _attachments.remove(a))),
                  ActionChip(label: const Text('Add files'), onPressed: _pickAttachments)
                ]),
                const SizedBox(height: 12),
                const Divider(),
                ListTile(title: const Text('Subtotal'), trailing: Text(totals['subtotal']!.toStringAsFixed(2))),
                ListTile(title: const Text('Discount'), trailing: Text('-${totals['discount']!.toStringAsFixed(2)}')),
                ListTile(title: const Text('Tax'), trailing: Text(totals['tax']!.toStringAsFixed(2))),
                ListTile(title: const Text('Total due', style: TextStyle(fontWeight: FontWeight.bold)), trailing: Text(totals['total']!.toStringAsFixed(2))),
                const SizedBox(height: 12),
                TextFormField(controller: _notesCtrl, decoration: const InputDecoration(labelText: 'Notes'), maxLines: 3),
              ]),
            ),
            Row(children: [
              ElevatedButton(onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                final bloc = context.read<InvoiceBloc>();
                // if custom tax provided, create it first
                if (_invoiceTaxMode == 'custom' && (_invoiceTaxLabelCtrl.text.trim().isNotEmpty)) {
                  final t = Tax(id: _uuid.v4(), label: _invoiceTaxLabelCtrl.text.trim(), type: _invoiceTaxCustomType, rate: double.tryParse(_invoiceTaxRateCtrl.text) ?? 0.0);
                  await DBService.instance.insertTax(t);
                  bloc.add(LoadAllEvent());
                  setState(() => _invoiceTaxId = t.id);
                }
                if (_invoiceDiscountMode == 'custom' && (_invoiceDiscountNameCtrl.text.trim().isNotEmpty)) {
                  final d = Discount(id: _uuid.v4(), name: _invoiceDiscountNameCtrl.text.trim(), type: _invoiceDiscountCustomType, value: double.tryParse(_invoiceDiscountValueCtrl.text) ?? 0.0);
                  await DBService.instance.insertDiscount(d);
                  bloc.add(LoadAllEvent());
                  setState(() => _invoiceDiscountId = d.id);
                }

                final id = _uuid.v4();
                final inv = Invoice(id: id, number: _numberCtrl.text.trim(), customerId: _selectedCustomerId ?? '', date: _dateIssued, dueDate: _dueDate, status: 'Sent', notes: _notesCtrl.text.trim(), taxId: _invoiceTaxId, discountId: _invoiceDiscountId, taxType: _taxType, discountType: _discountType, attachments: _attachments, items: _items);
                context.read<InvoiceBloc>().add(AddInvoiceEvent(inv));
                Navigator.pop(context);
              }, child: const Text('Save & Send')),
              const SizedBox(width: 8),
              OutlinedButton(onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                final bloc = context.read<InvoiceBloc>();
                if (_invoiceTaxMode == 'custom' && (_invoiceTaxLabelCtrl.text.trim().isNotEmpty)) {
                  final t = Tax(id: _uuid.v4(), label: _invoiceTaxLabelCtrl.text.trim(), type: _invoiceTaxCustomType, rate: double.tryParse(_invoiceTaxRateCtrl.text) ?? 0.0);
                  await DBService.instance.insertTax(t);
                  bloc.add(LoadAllEvent());
                  setState(() => _invoiceTaxId = t.id);
                }
                if (_invoiceDiscountMode == 'custom' && (_invoiceDiscountNameCtrl.text.trim().isNotEmpty)) {
                  final d = Discount(id: _uuid.v4(), name: _invoiceDiscountNameCtrl.text.trim(), type: _invoiceDiscountCustomType, value: double.tryParse(_invoiceDiscountValueCtrl.text) ?? 0.0);
                  await DBService.instance.insertDiscount(d);
                  bloc.add(LoadAllEvent());
                  setState(() => _invoiceDiscountId = d.id);
                }

                final id = _uuid.v4();
                final inv = Invoice(id: id, number: _numberCtrl.text.trim(), customerId: _selectedCustomerId ?? '', date: _dateIssued, dueDate: _dueDate, status: 'Draft', notes: _notesCtrl.text.trim(), taxId: _invoiceTaxId, discountId: _invoiceDiscountId, taxType: _taxType, discountType: _discountType, attachments: _attachments, items: _items);
                context.read<InvoiceBloc>().add(AddInvoiceEvent(inv));
                Navigator.pop(context);
              }, child: const Text('Save as Draft')),
            ],)
          ]),
        ),
      ),
    );
  }
}
