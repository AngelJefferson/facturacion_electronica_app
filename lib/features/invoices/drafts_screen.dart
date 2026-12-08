// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../../core/core.dart';
import 'invoice_detail_screen.dart';
import 'invoice_form_screen.dart';

class DraftsScreen extends StatefulWidget {
  const DraftsScreen({super.key});
  @override
  State<DraftsScreen> createState() => _DraftsScreenState();
}

class _DraftsScreenState extends State<DraftsScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await ApiClient.i.get('/borradores');
      if (mounted) setState(() => _items = extractList(r, 'borradores'));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit(Map<String, dynamic> d) async {
    try {
      final r = await ApiClient.i.get('/borradores/${d['id']}');
      final full = asMap(r['borrador']).isNotEmpty ? asMap(r['borrador']) : d;
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceFormScreen(draft: full)));
      _load();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _proforma(Map<String, dynamic> d) async {
    try {
      final bytes = await ApiClient.i.bytes('/borradores/${d['id']}/pdf');
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/proforma_${d['id']}.pdf');
      await f.writeAsBytes(bytes);
      await OpenFilex.open(f.path);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _emit(Map<String, dynamic> d) async {
    try {
      final pos = await LocationUtils.current();
      final r = await ApiClient.i.post('/borradores/${d['id']}/emitir', data: {'latitud': pos.latitude, 'longitud': pos.longitude});
      final id = toI(asMap(r['factura'])['id']);
      if (!mounted) return;
      showSnack(context, toS(r['mensaje'], 'Factura emitida'));
      if (id > 0) await Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceDetailScreen(id: id, poll: true)));
      _load();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _delete(Map<String, dynamic> d) async {
    if (!await confirmDialog(context, 'Eliminar borrador', '¿Eliminar el borrador #${d['id']}?')) return;
    try {
      await ApiClient.i.delete('/borradores/${d['id']}');
      _load();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Borradores')),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const InvoiceFormScreen()));
          _load();
        },
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Loading()
          : _error != null
              ? ErrorState(_error!, onRetry: _load)
              : _items.isEmpty
                  ? const EmptyState('No tienes borradores.')
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        itemCount: _items.length,
                        itemBuilder: (c, i) {
                          final d = _items[i];
                          final src = asMap(d['datos']).isNotEmpty ? asMap(d['datos']) : d;
                          return ListTile(
                            leading: const Icon(Icons.drafts_outlined),
                            title: Text('Borrador #${d['id']} · e-CF ${toS(src['tipo_ecf'])}'),
                            subtitle: Text('${toS(src['razon_social_receptor'], 'Sin cliente')} · ${fmtDate(d['creado'])}'),
                            trailing: PopupMenuButton<String>(
                              onSelected: (v) {
                                if (v == 'edit') _edit(d);
                                if (v == 'pdf') _proforma(d);
                                if (v == 'emit') _emit(d);
                                if (v == 'del') _delete(d);
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'edit', child: Text('Editar')),
                                PopupMenuItem(value: 'pdf', child: Text('Proforma PDF')),
                                PopupMenuItem(value: 'emit', child: Text('Emitir')),
                                PopupMenuItem(value: 'del', child: Text('Eliminar')),
                              ],
                            ),
                            onTap: () => _edit(d),
                          );
                        },
                      ),
                    ),
    );
  }
}
