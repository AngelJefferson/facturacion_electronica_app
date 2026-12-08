// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:signature/signature.dart';
import '../../core/core.dart';

class _PickerSheet extends StatefulWidget {
  final String title;
  final Future<Map<String, dynamic>> Function(String q) fetch;
  final String listKey;
  final String Function(Map<String, dynamic>) titleOf;
  final String Function(Map<String, dynamic>) subOf;
  const _PickerSheet({required this.title, required this.fetch, required this.listKey, required this.titleOf, required this.subOf});
  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _go('');
  }

  Future<void> _go(String q) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await widget.fetch(q);
      if (mounted) setState(() => _items = extractList(r, widget.listKey));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(children: [
          Padding(padding: const EdgeInsets.all(12), child: Text(widget.title, style: Theme.of(context).textTheme.titleMedium)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar'),
              onSubmitted: _go,
            ),
          ),
          Expanded(
            child: _loading
                ? const Loading()
                : _error != null
                    ? ErrorState(_error!)
                    : _items.isEmpty
                        ? const EmptyState('Sin resultados')
                        : ListView.builder(
                            itemCount: _items.length,
                            itemBuilder: (c, i) => ListTile(
                              title: Text(widget.titleOf(_items[i])),
                              subtitle: Text(widget.subOf(_items[i])),
                              onTap: () => Navigator.pop(context, _items[i]),
                            ),
                          ),
          ),
        ]),
      ),
    );
  }
}

Future<Map<String, dynamic>?> showClientPicker(BuildContext c) => showModalBottomSheet<Map<String, dynamic>>(
      context: c,
      isScrollControlled: true,
      builder: (_) => _PickerSheet(
        title: 'Seleccionar cliente',
        listKey: 'clientes',
        fetch: (q) => ApiClient.i.get('/clientes', query: {'por_pagina': 30, if (q.isNotEmpty) 'q': q}),
        titleOf: (m) => toS(m['nombre']),
        subOf: (m) => toS(m['rnc']),
      ),
    );

Future<Map<String, dynamic>?> showProductPicker(BuildContext c) => showModalBottomSheet<Map<String, dynamic>>(
      context: c,
      isScrollControlled: true,
      builder: (_) => _PickerSheet(
        title: 'Seleccionar producto',
        listKey: 'productos',
        fetch: (q) => ApiClient.i.get('/productos', query: {'por_pagina': 30, 'activo': 1, if (q.isNotEmpty) 'q': q}),
        titleOf: (m) => toS(m['nombre']),
        subOf: (m) => '${money(toD(m['precio']))} · ITBIS ${toD(m['tasa_itbis']).toStringAsFixed(0)}%',
      ),
    );

/// Editor de ítem de factura. Devuelve el ítem listo para el API.
Future<Map<String, dynamic>?> showItemEditor(BuildContext c, {Map<String, dynamic>? item}) =>
    showDialog<Map<String, dynamic>>(context: c, builder: (_) => _ItemEditor(item: item));

class _ItemEditor extends StatefulWidget {
  final Map<String, dynamic>? item;
  const _ItemEditor({this.item});
  @override
  State<_ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<_ItemEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _desc, _cant, _precio, _dcto;
  double _tasa = 18;
  int? _productoId;
  dynamic _bienServicio;
  dynamic _unidad;

  @override
  void initState() {
    super.initState();
    final i = widget.item ?? {};
    _desc = TextEditingController(text: toS(i['descripcion']));
    _cant = TextEditingController(text: i['cantidad'] == null ? '1' : toD(i['cantidad']).toString());
    _precio = TextEditingController(text: i['precio_unitario'] == null ? '' : toD(i['precio_unitario']).toString());
    _dcto = TextEditingController(text: i['descuento'] == null ? '0' : toD(i['descuento']).toString());
    _tasa = i['tasa_itbis'] == null ? 18 : toD(i['tasa_itbis']);
    _productoId = i['producto_id'] == null ? null : toI(i['producto_id']);
    _bienServicio = i['bien_servicio'];
    _unidad = i['unidad_medida'];
  }

  Future<void> _fromCatalog() async {
    final p = await showProductPicker(context);
    if (p == null) return;
    setState(() {
      _productoId = toI(p['id']);
      _desc.text = toS(p['nombre']);
      _precio.text = toD(p['precio']).toString();
      _tasa = toD(p['tasa_itbis']);
      _bienServicio = p['bien_servicio'];
      _unidad = p['unidad_medida'];
    });
  }

  @override
  Widget build(BuildContext context) {
    final rates = [...context.read<CatalogosProvider>().itbisRates];
    if (!rates.contains(_tasa)) rates.add(_tasa);
    return AlertDialog(
      title: const Text('Ítem'),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            OutlinedButton.icon(onPressed: _fromCatalog, icon: const Icon(Icons.inventory_2_outlined), label: const Text('Elegir del catálogo')),
            AppField(_desc, 'Descripción', required: true),
            AppField(_cant, 'Cantidad', type: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => toD(v) <= 0 ? 'Debe ser mayor a 0' : null),
            AppField(_precio, 'Precio unitario', type: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => (v == null || double.tryParse(v) == null) ? 'Inválido' : null),
            AppField(_dcto, 'Descuento (monto)', type: const TextInputType.numberWithOptions(decimal: true)),
            Wrap(spacing: 6, children: [
              for (final r in rates)
                ChoiceChip(label: Text('${r.toStringAsFixed(r % 1 == 0 ? 0 : 1)}%'), selected: _tasa == r, onSelected: (_) => setState(() => _tasa = r)),
            ]),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () {
            if (!(_form.currentState?.validate() ?? false)) return;
            Navigator.pop(context, <String, dynamic>{
              if (_productoId != null) 'producto_id': _productoId,
              'descripcion': _desc.text.trim(),
              'cantidad': toD(_cant.text),
              'precio_unitario': toD(_precio.text),
              'tasa_itbis': _tasa,
              'descuento': toD(_dcto.text),
              if (_bienServicio != null) 'bien_servicio': _bienServicio,
              if (_unidad != null) 'unidad_medida': _unidad,
            });
          },
          child: const Text('Aceptar'),
        ),
      ],
    );
  }
}

/// Pizarra de firma; devuelve PNG o null.
Future<Uint8List?> showSignatureDialog(BuildContext c) => showDialog<Uint8List>(context: c, builder: (_) => const _SignatureDialog());

class _SignatureDialog extends StatefulWidget {
  const _SignatureDialog();
  @override
  State<_SignatureDialog> createState() => _SignatureDialogState();
}

class _SignatureDialogState extends State<_SignatureDialog> {
  final SignatureController _ctrl = SignatureController(penStrokeWidth: 3, penColor: Colors.black, exportBackgroundColor: Colors.white);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Firma del cliente'),
      content: Signature(controller: _ctrl, height: 220, width: 300, backgroundColor: Colors.white),
      actions: [
        TextButton(onPressed: () => _ctrl.clear(), child: const Text('Limpiar')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () async {
            if (_ctrl.isEmpty) return;
            final png = await _ctrl.toPngBytes();
            if (context.mounted) Navigator.pop(context, png);
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
