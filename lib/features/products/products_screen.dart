// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import '../../core/core.dart';
import 'product_form_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final GlobalKey<PagedListState> _key = GlobalKey<PagedListState>();
  String? _tipo;

  Future<void> _open([Map<String, dynamic>? p]) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ProductFormScreen(product: p)));
    if (ok == true) _key.currentState?.reload();
  }

  Future<void> _delete(Map<String, dynamic> p) async {
    if (!await confirmDialog(context, 'Eliminar', '¿Eliminar ${toS(p['nombre'])}?')) return;
    try {
      await ApiClient.i.delete('/productos/${p['id']}');
      _key.currentState?.reload();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Productos y servicios')),
      floatingActionButton: FloatingActionButton(onPressed: () => _open(), child: const Icon(Icons.add)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(children: [
            for (final o in const [[null, 'Todos'], ['producto', 'Productos'], ['servicio', 'Servicios']])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(o[1]!),
                  selected: _tipo == o[0],
                  onSelected: (_) => setState(() => _tipo = o[0]),
                ),
              ),
          ]),
        ),
        Expanded(
          child: PagedList(
            key: _key,
            listKey: 'productos',
            filterKey: _tipo,
            searchHint: 'Buscar producto',
            emptyText: 'No hay productos o servicios.',
            fetch: (p, q) => ApiClient.i.get('/productos', query: {
              'pagina': p,
              'por_pagina': AppConfig.perPage,
              if (_tipo != null) 'tipo': _tipo,
              if (q.isNotEmpty) 'q': q,
            }),
            itemBuilder: (ctx, p, reload) => ListTile(
              leading: Icon(toS(p['tipo']) == 'servicio' ? Icons.handyman_outlined : Icons.inventory_2_outlined),
              title: Text(toS(p['nombre'])),
              subtitle: Text('${toS(p['codigo'])} · ITBIS ${toD(p['tasa_itbis']).toStringAsFixed(0)}%'
                  '${toB(p['activo'], true) ? '' : ' · Inactivo'}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(money(toD(p['precio']))),
                  Text('c/ITBIS ${money(toD(p['precio_con_itbis']))}', style: const TextStyle(fontSize: 11)),
                ]),
                IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delete(p)),
              ]),
              onTap: () => _open(p),
            ),
          ),
        ),
      ]),
    );
  }
}
