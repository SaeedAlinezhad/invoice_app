import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/invoice_bloc.dart';
import '../bloc/invoice_state.dart';
import '../bloc/invoice_event.dart';
import 'dashboard_screen.dart';
import 'clients_list_screen.dart';
import 'invoice_edit_screen.dart';
import 'invoice_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // already loaded in main via LoadAllEvent
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<InvoiceBloc, InvoiceState>(builder: (context, state) {
      final invoices = state.invoices;
      return Scaffold(
        appBar: AppBar(title: const Text('Invoices')),
        drawer: Drawer(
          child: ListView(padding: EdgeInsets.zero, children: [
            const DrawerHeader(child: Text('Invoice App')),
            ListTile(title: const Text('Dashboard'), leading: const Icon(Icons.dashboard), onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const DashboardScreen()));
            }),
            ListTile(title: const Text('Clients'), leading: const Icon(Icons.people), onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ClientsListScreen()));
            }),
            ListTile(title: const Text('Invoices'), leading: const Icon(Icons.receipt_long), onTap: () => Navigator.pop(context)),
          ]),
        ),
        body: state.loading
            ? const Center(child: CircularProgressIndicator())
            : invoices.isEmpty
                ? const Center(child: Text('No invoices yet'))
                : ListView.separated(
                    itemCount: invoices.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final inv = invoices[i];
                      return ListTile(
                        title: Text(inv.number),
                        subtitle: Text('Total: ${inv.total.toStringAsFixed(2)}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_forever),
                          onPressed: () async {
                            context.read<InvoiceBloc>().add(DeleteInvoiceEvent(inv.id));
                          },
                        ),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceDetailScreen(invoice: inv))),
                      );
                    },
                  ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InvoiceEditScreen())),
          child: const Icon(Icons.add),
        ),
      );
    });
  }
}
