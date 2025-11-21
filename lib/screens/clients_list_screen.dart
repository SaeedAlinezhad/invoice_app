import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/invoice_bloc.dart';
import '../bloc/invoice_state.dart';
import 'client_edit_screen.dart';
import 'client_detail_screen.dart';

class ClientsListScreen extends StatelessWidget {
  const ClientsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<InvoiceBloc, InvoiceState>(builder: (context, state) {
      final customers = state.customers;
      final invoices = state.invoices;
      return Scaffold(
        appBar: AppBar(title: const Text('Clients')),
        body: ListView.separated(
          itemCount: customers.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final c = customers[i];
            final outstanding = invoices.where((inv) => inv.customerId == c.id).fold(0.0, (s, inv) => s + inv.balance);
            return ListTile(
              title: Text(c.name),
              subtitle: Text('${c.company.isNotEmpty ? '${c.company} · ' : ''}${c.email}'),
              trailing: Text(outstanding.toStringAsFixed(2), style: TextStyle(color: outstanding > 0 ? Colors.red : Colors.green)),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ClientDetailScreen(client: c))),
            );
          },
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ClientEditScreen())),
          child: const Icon(Icons.person_add),
        ),
      );
    });
  }
}
