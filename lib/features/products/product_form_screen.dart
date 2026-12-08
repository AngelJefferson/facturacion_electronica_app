// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';

class ProductFormScreen extends StatefulWidget {
  final Map<String, dynamic>? product;
  const ProductFormScreen({super.key, this.product});
  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _codigo, _nombre, _desc, _cat, _precio;
  double _tasa = 18;
  String _tipo = 'producto';
  String? _unidad;
  bool _activo = true;
  bool _busy = false;
  List<Opt> _unidades = [];

  @override
  void initState() {
    super.initState();
    final p = widget.product ?? {};
    _codigo = TextEditingController(text: toS(p['codigo']));
    _nombre = TextEditingController(text: toS(p['nombre']));
    _desc = TextEditingController(text: toS(p['descripcion']));
    _cat = TextEditingController(text: toS(p['categoria']));
    _precio = TextEditingController(text: p['precio'] == null ? '' : toD(p['precio']).toString());
    _tasa = p['tasa_itbis'] == null ? 18 : toD(p['tasa_itbis']);
    _tipo = toS(p['tipo']) == 'servicio' ? 'servicio' : 'producto';
    _unidad = toS(p['unidad_medida']).isEmpty ? null : toS(p['unidad_medida']);
    _activo = toB(p['activo'], true);
    context.read<CatalogosProvider>().options('unidades_medida').then((u) {
      if (mounted) setState(() => _unidades = u);
    });
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    final body = <String, dynamic>{
      'nombre': _nombre.text.trim(),
      'precio': toD(_precio.text),
      'tasa_itbis': _tasa,
      'tipo': _tipo,
      'bien_servicio': _tipo == 'servicio' ? 2 : 1,
      'activo': _activo,
      if (_codigo.text.trim().isNotEmpty) 'codigo': _codigo.text.trim(),
      if (_desc.text.trim().isNotEmpty) 'descripcion': _desc.text.trim(),
      if (_cat.text.trim().isNotEmpty) 'categoria': _cat.text.trim(),
      if (_unidad != null) 'unidad_medida': int.tryParse(_unidad!) ?? _unidad,
    };
    try {
      if (widget.product == null) {
        await ApiClient.i.post('/productos', data: body);
      } else {
        await ApiClient.i.put('/productos/${widget.product!['id']}', data: body);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rates = context.watch<CatalogosProvider>().itbisRates;
    if (!rates.contains(_tasa)) rates.add(_tasa);
    return Scaffold(
      appBar: AppBar(title: Text(widget.product == null ? 'Nuevo producto' : 'Editar producto')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'producto', label: Text('Producto'), icon: Icon(Icons.inventory_2_outlined)),
                ButtonSegment(value: 'servicio', label: Text('Servicio'), icon: Icon(Icons.handyman_outlined)),
              ],
              selected: {_tipo},
              onSelectionChanged: (s) => setState(() => _tipo = s.first),
            ),
            AppField(_codigo, 'Código'),
            AppField(_nombre, 'Nombre', required: true),
            AppField(_desc, 'Descripción', lines: 2),
            AppField(_cat, 'Categoría'),
            AppField(_precio, 'Precio (sin ITBIS)', required: true, type: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => (v == null || double.tryParse(v.replaceAll(',', '')) == null) ? 'Precio inválido' : null),
            const Text('Tasa de ITBIS'),
            Wrap(spacing: 8, children: [
              for (final r in rates)
                ChoiceChip(label: Text('${r.toStringAsFixed(r % 1 == 0 ? 0 : 1)}%'), selected: _tasa == r, onSelected: (_) => setState(() => _tasa = r)),
            ]),
            const SizedBox(height: 10),
            OptDropdown(label: 'Unidad de medida', value: _unidad, options: _unidades, onChanged: (v) => setState(() => _unidad = v)),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Activo'), value: _activo, onChanged: (v) => setState(() => _activo = v)),
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: _busy ? null : _save, child: _busy ? const CircularProgressIndicator() : const Text('Guardar')),
            ),
          ]),
        ),
      ),
    );
  }
}
