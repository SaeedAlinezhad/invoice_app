import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../models/customer.dart';
import '../bloc/invoice_bloc.dart';
import '../bloc/invoice_event.dart';

class ClientEditScreen extends StatefulWidget {
  const ClientEditScreen({super.key, this.client});
  final Customer? client;

  @override
  State<ClientEditScreen> createState() => _ClientEditScreenState();
}

class _ClientEditScreenState extends State<ClientEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _company = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _tax = TextEditingController();
  final _reg = TextEditingController();
  final _notes = TextEditingController();
  final _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    final c = widget.client;
    if (c != null) {
      _name.text = c.name;
      _company.text = c.company;
      _email.text = c.email;
      _phone.text = c.phone;
      _address.text = c.address;
      _tax.text = c.taxId;
      _reg.text = c.registrationNumber;
      _notes.text = c.notes;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.client == null ? 'Add Client' : 'Edit Client')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Form(
          key: _formKey,
          child: ListView(children: [
            TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Name'), validator: (v) => (v == null || v.isEmpty) ? 'Required' : null),
            TextFormField(controller: _company, decoration: const InputDecoration(labelText: 'Company')),
            TextFormField(controller: _email, decoration: const InputDecoration(labelText: 'Email')),
            TextFormField(controller: _phone, decoration: const InputDecoration(labelText: 'Phone')),
            TextFormField(controller: _address, decoration: const InputDecoration(labelText: 'Address')),
            TextFormField(controller: _tax, decoration: const InputDecoration(labelText: 'Tax ID')),
            TextFormField(controller: _reg, decoration: const InputDecoration(labelText: 'Registration number')),
            TextFormField(controller: _notes, decoration: const InputDecoration(labelText: 'Notes'), maxLines: 3),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                final id = widget.client?.id ?? _uuid.v4();
                final c = Customer(id: id, name: _name.text.trim(), company: _company.text.trim(), address: _address.text.trim(), email: _email.text.trim(), phone: _phone.text.trim(), taxId: _tax.text.trim(), registrationNumber: _reg.text.trim(), notes: _notes.text.trim());
                context.read<InvoiceBloc>().add(AddCustomerEvent(c));
                Navigator.pop(context, c);
              },
              child: const Text('Save Client'),
            )
          ]),
        ),
      ),
    );
  }
}
