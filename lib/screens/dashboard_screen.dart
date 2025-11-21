import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/db_service.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Future<Map<String, dynamic>> _loadSummary() async {
    final db = DBService.instance;
    final invoices = await db.getInvoices();
    final payments = await db.getPayments();
    final clients = await db.getCustomers();
    double revenue = payments.fold(0.0, (s, p) => s + p.amount);
    int paid = invoices.where((i) => i.status == 'Paid').length;
    int unpaid = invoices.where((i) => i.status != 'Paid').length;
    int overdue = invoices.where((i) => i.status == 'Overdue').length;
    return {'invoices': invoices.length, 'paid': paid, 'unpaid': unpaid, 'overdue': overdue, 'revenue': revenue, 'clients': clients.length};
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: FutureBuilder<Map<String, dynamic>>(
          future: _loadSummary(),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
            final data = snap.data!;
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 12, runSpacing: 12, children: [
                _card('Total invoices', data['invoices'].toString(), Colors.blue),
                _card('Paid', data['paid'].toString(), Colors.green),
                _card('Unpaid', data['unpaid'].toString(), Colors.orange),
                _card('Overdue', data['overdue'].toString(), Colors.red),
                _card('Revenue', data['revenue'].toStringAsFixed(2), Colors.purple),
                _card('Clients', data['clients'].toString(), Colors.teal),
              ]),
              const SizedBox(height: 18),
              const Text('Revenue (last N payments)', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SizedBox(height: 160, child: _simpleLineChart()),
            ]);
          },
        ),
      ),
    );
  }

  Widget _card(String title, String value, Color color) {
    return Card(
      child: SizedBox(
        width: 150,
        height: 80,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(fontSize: 18, color: color, fontWeight: FontWeight.bold)),
          ]),
        ),
      ),
    );
  }

  static Widget _simpleLineChart() {
    final spots = List.generate(7, (i) => FlSpot(i.toDouble(), (i * 10 + 20).toDouble()));
    return LineChart(LineChartData(lineBarsData: [LineChartBarData(spots: spots, isCurved: true, color: Colors.blue)]));
  }
}
