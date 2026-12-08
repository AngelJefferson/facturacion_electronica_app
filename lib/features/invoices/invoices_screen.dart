// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import '../../core/core.dart';
import 'drafts_screen.dart';
import 'invoice_detail_screen.dart';
import 'invoice_form_screen.dart';
import 'invoices_map_screen.dart';

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});
  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  final GlobalKey<PagedListState> _key = GlobalKey<PagedListState>();
  String? _tipo;

  Future<void> _push(Widget w) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    _key.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    const tipos = [[null, 'Todas'], ['31', '31'], ['32', '32'], ['33', '33 ND'], ['34', '34 NC'], ['44', '44'], ['45', '45']];
    return Scaffold(
      appBar: AppBar(title: const Text('Facturas'), actions: [
        IconButton(icon: const Icon(Icons.drafts_outlined), tooltip: 'Borradores', onPressed: () => _push(const DraftsScreen())),
        IconButton(icon: const Icon(Icons.map_outlined), tooltip: 'Mapa', onPressed: () => _push(const InvoicesMapScreen())),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _push(const InvoiceFormScreen()),
        icon: const Icon(Icons.add),
        label: const Text('Emitir'),
      ),
      body: Column(children: [
        SizedBox(
          height: 52,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            for (final t in tipos)
              Padding(
                padding: const EdgeInsets.only(right: 8, top: 8),
                child: ChoiceChip(label: Text(t[1]!), selected: _tipo == t[0], onSelected: (_) => setState(() => _tipo = t[0])),
              ),
          ]),
        ),
        Expanded(
          child: PagedList(
            key: _key,
            listKey: 'facturas',
            searchable: false,
            filterKey: _tipo,
            emptyText: 'No hay facturas todavía.',
            fetch: (p, q) => ApiClient.i.get('/facturas', query: {
              'pagina': p,
              'por_pagina': AppConfig.perPage,
              if (_tipo != null) 'tipo_ecf': _tipo,
            }),
            itemBuilder: (ctx, f, reload) {
              final rec = asMap(f['receptor']);
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: ListTile(
                  title: Text('${toS(f['tipo_nombre'], 'e-CF ${toS(f['tipo_ecf'])}')}  ${toB(f['anulada']) ? '(ANULADA)' : ''}'),
                  subtitle: Text('${toS(f['ncf'], 'Sin NCF')}\n${toS(rec['razon_social'], 'Consumidor final')} · ${fmtDate(f['fecha_emision'])}'),
                  isThreeLine: true,
                  trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(money(toD(f['total'])), style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(toS(f['estado_dgii']), style: const TextStyle(fontSize: 11)),
                  ]),
                  onTap: () => _push(InvoiceDetailScreen(id: toI(f['id']))),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
