// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import '../../core/core.dart';
import 'client_form_screen.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});
  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  final GlobalKey<PagedListState> _key = GlobalKey<PagedListState>();

  Future<void> _open([Map<String, dynamic>? c]) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ClientFormScreen(client: c)));
    if (ok == true) _key.currentState?.reload();
  }

  Future<void> _delete(Map<String, dynamic> c) async {
    if (!await confirmDialog(context, 'Eliminar cliente', '¿Eliminar a ${toS(c['nombre'])}?')) return;
    try {
      await ApiClient.i.delete('/clientes/${c['id']}');
      _key.currentState?.reload();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Clientes')),
      floatingActionButton: FloatingActionButton(onPressed: () => _open(), child: const Icon(Icons.person_add)),
      body: PagedList(
        key: _key,
        listKey: 'clientes',
        searchHint: 'Buscar por nombre o RNC',
        emptyText: 'Aún no tienes clientes.\nToca + para crear el primero.',
        fetch: (p, q) => ApiClient.i.get('/clientes', query: {
          'pagina': p,
          'por_pagina': AppConfig.perPage,
          'orden': 'nombre',
          if (q.isNotEmpty) 'q': q,
        }),
        itemBuilder: (ctx, c, reload) => ListTile(
          leading: CircleAvatar(child: Text(toS(c['nombre'], '?').isEmpty ? '?' : toS(c['nombre']).substring(0, 1).toUpperCase())),
          title: Text(toS(c['nombre'])),
          subtitle: Text([toS(c['rnc']), toS(c['telefono']), toS(c['correo'])].where((e) => e.isNotEmpty).join(' · ')),
          trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delete(c)),
          onTap: () => _open(c),
        ),
      ),
    );
  }
}
