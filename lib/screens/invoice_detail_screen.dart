import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/invoice.dart';
import '../services/db_service.dart';
import '../models/tax.dart';
import '../models/discount.dart';

Future<Uint8List> _generatePdfBytes(Invoice invoice) async {
  final pdf = pw.Document();

  pdf.addPage(pw.MultiPage(build: (pw.Context ctx) {
    return [
      pw.Text('Invoice: ${invoice.number}', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 8),
      pw.Text('Date: ${invoice.date.toLocal().toIso8601String().split('T').first}'),
      pw.SizedBox(height: 12),
      pw.Text('Items', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      pw.TableHelper.fromTextArray(
        data: <List<String>>[
          <String>['Item', 'Description', 'Qty', 'Unit', 'Total'],
          ...invoice.items.map((it) => [it.name, it.description ?? '', it.quantity.toString(), it.unitPrice.toStringAsFixed(2), it.lineTotal.toStringAsFixed(2)])
        ],
      ),
      pw.SizedBox(height: 12),
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.end, children: [
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Text('Subtotal: ${invoice.subtotal.toStringAsFixed(2)}'),
          pw.Text('Tax: ${invoice.tax.toStringAsFixed(2)}'),
          pw.Text('Total: ${invoice.total.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ])
      ])
    ];
  }));

  return pdf.save();
}

class InvoiceDetailScreen extends StatelessWidget {
  final Invoice invoice;
  const InvoiceDetailScreen({super.key, required this.invoice});

  Future<Map<String, double>> _computeTotals(Invoice invoice, List<Tax> taxes, List<Discount> discounts) async {
    double subtotal = 0.0;
    double taxTotal = 0.0;
    double discountTotal = 0.0;

    for (final it in invoice.items) {
      subtotal += it.lineTotal;
      if (it.discountId != null && it.discountId!.isNotEmpty) {
        final d = discounts.firstWhere((x) => x.id == it.discountId, orElse: () => Discount(id: '', name: '', value: 0.0));
        if (d.id.isNotEmpty) {
          if (d.type == 'percent') { discountTotal += it.lineTotal * d.value / 100.0; }
          else { discountTotal += d.value; }
        }
      }
      if (it.taxId != null && it.taxId!.isNotEmpty) {
        final t = taxes.firstWhere((x) => x.id == it.taxId, orElse: () => Tax(id: '', label: '', rate: 0.0));
        if (t.id.isNotEmpty) {
          if (t.type == 'percent') { taxTotal += it.lineTotal * t.rate / 100.0; }
          else { taxTotal += t.rate; }
        }
      }
    }

    // invoice-level discount
    if (invoice.discountType == 'percent' && invoice.discountId != null && invoice.discountId!.isNotEmpty) {
      final d = discounts.firstWhere((x) => x.id == invoice.discountId, orElse: () => Discount(id: '', name: '', value: 0.0));
      if (d.id.isNotEmpty) { discountTotal += subtotal * d.value / 100.0; }
    } else if (invoice.discountType == 'fixed' && invoice.discountId != null && invoice.discountId!.isNotEmpty) {
      final d = discounts.firstWhere((x) => x.id == invoice.discountId, orElse: () => Discount(id: '', name: '', value: 0.0));
      if (d.id.isNotEmpty) { discountTotal += d.value; }
    }

    // invoice-level tax
    if (invoice.taxType == 'per_invoice' && invoice.taxId != null && invoice.taxId!.isNotEmpty) {
      final t = taxes.firstWhere((x) => x.id == invoice.taxId, orElse: () => Tax(id: '', label: '', rate: 0.0));
      if (t.id.isNotEmpty) {
        if (t.type == 'percent') { taxTotal += (subtotal - discountTotal) * t.rate / 100.0; }
        else { taxTotal += t.rate; }
      }
    }

    final total = subtotal - discountTotal + taxTotal;
    return {'subtotal': subtotal, 'tax': taxTotal, 'discount': discountTotal, 'total': total};
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(invoice.number), actions: [
        IconButton(
          icon: const Icon(Icons.picture_as_pdf),
          onPressed: () async {
            final bytes = await _generatePdfBytes(invoice);
            await Printing.layoutPdf(onLayout: (_) => bytes);
          },
        )
      ]),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: FutureBuilder<List<dynamic>>(
          future: Future.wait([DBService.instance.getTaxes(), DBService.instance.getDiscounts()]),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final taxes = (snap.data?[0] as List<Tax>? ) ?? <Tax>[];
            final discounts = (snap.data?[1] as List<Discount>? ) ?? <Discount>[];

            final totals = _computeTotals(invoice, taxes, discounts);

            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Date: ${invoice.date.toLocal().toIso8601String().split('T').first}'),
              const SizedBox(height: 8),
              Text('Customer ID: ${invoice.customerId}'),
              const SizedBox(height: 8),
              const Text('Items', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: invoice.items.length,
                  itemBuilder: (context, i) {
                    final it = invoice.items[i];
                    final taxLabel = it.taxId != null ? (taxes.firstWhere((t) => t.id == it.taxId, orElse: () => Tax(id: '', label: '', rate: 0.0)).label) : '—';
                    final discLabel = it.discountId != null ? (discounts.firstWhere((d) => d.id == it.discountId, orElse: () => Discount(id: '', name: '', value: 0.0)).name) : '—';
                    return ListTile(
                      title: Text(it.name),
                      subtitle: Text('${it.description ?? ''}\n${it.quantity} × ${it.unitPrice.toStringAsFixed(2)} • Tax: $taxLabel • Disc: $discLabel'),
                      trailing: Text(it.lineTotal.toStringAsFixed(2)),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              FutureBuilder<Map<String, double>>(future: totals, builder: (c2, s2) {
                if (!s2.hasData) return const SizedBox.shrink();
                final t = s2.data!;
                return Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('Subtotal: ${t['subtotal']!.toStringAsFixed(2)}'),
                  Text('Discount: -${t['discount']!.toStringAsFixed(2)}'),
                  Text('Tax: ${t['tax']!.toStringAsFixed(2)}'),
                  Text('Total: ${t['total']!.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                ]);
              })
            ]);
          },
        ),
      ),
    );
  }
}
