import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/customer.dart';
import '../bloc/invoice_bloc.dart';
import '../bloc/invoice_state.dart';
import 'client_edit_screen.dart';
import 'invoice_edit_screen.dart';

class ClientDetailScreen extends StatelessWidget {
  final Customer client;
  const ClientDetailScreen({super.key, required this.client});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<InvoiceBloc, InvoiceState>(builder: (context, state) {
      final invoices = state.invoices.where((inv) => inv.customerId == client.id).toList();
      final totalOutstanding = invoices.fold(0.0, (s, inv) => s + inv.balance);
      return Scaffold(
        appBar: AppBar(title: Text(client.name), actions: [
          IconButton(icon: const Icon(Icons.edit), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ClientEditScreen(client: client)))),
        ]),
        body: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(client.company, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(client.address),
            const SizedBox(height: 8),
            Text('Email: ${client.email}'),
            Text('Phone: ${client.phone}'),
            const SizedBox(height: 12),
            Text('Outstanding: ${totalOutstanding.toStringAsFixed(2)}', style: const TextStyle(fontSize: 16, color: Colors.red)),
            const SizedBox(height: 12),
            const Text('Invoices', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: invoices.length,
                itemBuilder: (context, i) {
                  final inv = invoices[i];
                  return ListTile(title: Text(inv.number), subtitle: Text('Due: ${inv.dueDate?.toLocal().toIso8601String().split('T').first ?? '—'}'), trailing: Text(inv.balance.toStringAsFixed(2)));
                },
              ),
            )
          ]),
        ),
        floatingActionButton: FloatingActionButton(
          child: const Icon(Icons.add),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceEditScreen(initialCustomerId: client.id))),
        ),
      );
    });
  }
}
