// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';
import 'invoice_detail_screen.dart';
import 'pickers.dart';

class InvoiceFormScreen extends StatefulWidget {
  /// Borrador existente (opcional).
  final Map<String, dynamic>? draft;
  const InvoiceFormScreen({super.key, this.draft});
  @override
  State<InvoiceFormScreen> createState() => _InvoiceFormScreenState();
}

class _InvoiceFormScreenState extends State<InvoiceFormScreen> {
  final _form = GlobalKey<FormState>();
  String _tipo = '31';
  int? _clienteId;
  final _rnc = TextEditingController();
  final _razon = TextEditingController();
  final _dir = TextEditingController();
  final _notas = TextEditingController();
  String _moneda = 'DOP';
  String? _tipoPago;
  String? _formaPago;
  final List<Map<String, dynamic>> _items = [];
  Map<String, dynamic>? _calc;
  bool _busy = false;
  int? _draftId;
  final String _uid = 'app-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(999999)}';
  List<Opt> _tipos = [], _tiposPago = [], _formas = [], _monedas = [];

  @override
  void initState() {
    super.initState();
    final d = widget.draft;
    if (d != null) {
      final src = asMap(d['datos']).isNotEmpty ? asMap(d['datos']) : d;
      _draftId = d['id'] == null ? null : toI(d['id']);
      _tipo = toS(src['tipo_ecf'], '31');
      _clienteId = src['cliente_id'] == null ? null : toI(src['cliente_id']);
      _rnc.text = toS(src['rnc_receptor']);
      _razon.text = toS(src['razon_social_receptor']);
      _dir.text = toS(src['direccion_receptor']);
      _notas.text = toS(src['notas']);
      _moneda = toS(src['moneda'], 'DOP');
      _tipoPago = src['tipo_pago'] == null ? null : toS(src['tipo_pago']);
      _formaPago = src['forma_pago'] == null ? null : toS(src['forma_pago']);
      _items.addAll(asList(src['items']));
    }
    _loadCats();
  }

  Future<void> _loadCats() async {
    final c = context.read<CatalogosProvider>();
    final r = await Future.wait([
      c.options('tipos_ecf'), c.options('tipos_pago'), c.options('formas_pago'), c.options('monedas'),
    ]);
    if (!mounted) return;
    setState(() {
      // Solo los tipos que se emiten desde esta pantalla.
      _tipos = r[0].where((o) => ['31', '32', '44', '45'].contains(o.value)).toList();
      if (_tipos.isEmpty) _tipos = r[0];
      _tiposPago = r[1];
      _formas = r[2];
      _monedas = r[3];
    });
  }

  @override
  void dispose() {
    _rnc.dispose();
    _razon.dispose();
    _dir.dispose();
    _notas.dispose();
    super.dispose();
  }

  void _dirty() {
    if (_calc != null) setState(() => _calc = null);
  }

  dynamic _num(String? v) => v == null ? null : (int.tryParse(v) ?? v);

  Map<String, dynamic> _emitBody() => {
        'tipo_ecf': _tipo,
        if (_clienteId != null) 'cliente_id': _clienteId,
        if (_rnc.text.trim().isNotEmpty) 'rnc_receptor': _rnc.text.replaceAll(RegExp(r'[^0-9]'), ''),
        if (_razon.text.trim().isNotEmpty) 'razon_social_receptor': _razon.text.trim(),
        if (_dir.text.trim().isNotEmpty) 'direccion_receptor': _dir.text.trim(),
        'items': _items,
        if (_tipoPago != null) 'tipo_pago': _num(_tipoPago),
        if (_formaPago != null) 'forma_pago': _num(_formaPago),
        if (_notas.text.trim().isNotEmpty) 'notas': _notas.text.trim(),
        'uid': _uid,
      };

  Map<String, dynamic> _calcBody() => {
        'tipo_ecf': _tipo,
        if (_clienteId != null) 'cliente_id': _clienteId,
        if (_rnc.text.trim().isNotEmpty) 'rnc_receptor': _rnc.text.replaceAll(RegExp(r'[^0-9]'), ''),
        if (_razon.text.trim().isNotEmpty) 'razon_social_receptor': _razon.text.trim(),
        'items': _items,
        'moneda': _moneda,
      };

  bool _valid() {
    if (!(_form.currentState?.validate() ?? false)) return false;
    if (_items.isEmpty) {
      showSnack(context, 'Agrega al menos un ítem.');
      return false;
    }
    return true;
  }

  Future<void> _pickClient() async {
    final c = await showClientPicker(context);
    if (c == null) return;
    setState(() {
      _clienteId = toI(c['id']);
      _rnc.text = toS(c['rnc']);
      _razon.text = toS(c['nombre']);
      _dir.text = toS(c['direccion']);
      _calc = null;
    });
  }

  Future<void> _lookupRnc() async {
    final rnc = _rnc.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (rnc.isEmpty) return;
    try {
      final r = await ApiClient.i.get('/rnc/$rnc');
      final k = asMap(r['contribuyente']);
      setState(() {
        _razon.text = toS(k['nombre']);
        _calc = null;
      });
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _editItem([int? index]) async {
    final it = await showItemEditor(context, item: index == null ? null : _items[index]);
    if (it == null) return;
    setState(() {
      if (index == null) {
        _items.add(it);
      } else {
        _items[index] = it;
      }
      _calc = null;
    });
  }

  Future<void> _calcular() async {
    if (!_valid()) return;
    setState(() => _busy = true);
    try {
      final r = await ApiClient.i.post('/facturas/calcular', data: _calcBody());
      if (mounted) setState(() => _calc = asMap(r['calculo']));
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _emitir() async {
    if (!_valid()) return;
    if (_calc == null || !toB(_calc!['valida_para_emitir'])) {
      showSnack(context, 'Primero calcula la factura y verifica que sea válida para emitir.');
      return;
    }
    setState(() => _busy = true);
    try {
      final pos = await LocationUtils.current(); // GPS real obligatorio
      Map<String, dynamic> r;
      if (_draftId != null) {
        await ApiClient.i.put('/borradores/$_draftId', data: {..._emitBody(), 'moneda': _moneda});
        r = await ApiClient.i.post('/borradores/$_draftId/emitir', data: {'latitud': pos.latitude, 'longitud': pos.longitude});
      } else {
        r = await ApiClient.i.post('/facturas', data: {..._emitBody(), 'latitud': pos.latitude, 'longitud': pos.longitude});
      }
      final id = toI(asMap(r['factura'])['id']);
      if (!mounted) return;
      showSnack(context, toS(r['mensaje'], 'Factura emitida'));
      if (id > 0) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => InvoiceDetailScreen(id: id, poll: true)));
      } else {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _guardarBorrador() async {
    if (_items.isEmpty) {
      showSnack(context, 'Agrega al menos un ítem.');
      return;
    }
    setState(() => _busy = true);
    try {
      final body = {..._emitBody(), 'moneda': _moneda};
      final r = _draftId == null
          ? await ApiClient.i.post('/borradores', data: body)
          : await ApiClient.i.put('/borradores/$_draftId', data: body);
      final b = asMap(r['borrador']);
      if (b['id'] != null) _draftId = toI(b['id']);
      if (mounted) showSnack(context, toS(r['mensaje'], 'Borrador guardado'));
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _calcCard() {
    final c = _calc!;
    final avisos = (c['avisos'] is List) ? (c['avisos'] as List).map((e) => e.toString()).toList() : <String>[];
    Widget row(String l, dynamic v, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(l, style: TextStyle(fontWeight: bold ? FontWeight.bold : null)),
            Text(money(toD(v), ''), style: TextStyle(fontWeight: bold ? FontWeight.bold : null)),
          ]),
        );
    final conv = asMap(c['conversion']);
    return Card(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          row('Descuentos', c['descuentos']),
          if (toD(c['gravado_18']) > 0) row('Gravado 18%', c['gravado_18']),
          if (toD(c['gravado_16']) > 0) row('Gravado 16%', c['gravado_16']),
          if (toD(c['exento']) > 0) row('Exento', c['exento']),
          row('Subtotal', c['subtotal']),
          if (toD(c['itbis_18']) > 0) row('ITBIS 18%', c['itbis_18']),
          if (toD(c['itbis_16']) > 0) row('ITBIS 16%', c['itbis_16']),
          row('Total ITBIS', c['total_itbis']),
          const Divider(),
          row('TOTAL', c['total'], bold: true),
          if (conv.isNotEmpty) Text('≈ ${toS(conv['resultado'])} ${toS(conv['a'])} (tasa ${toS(conv['tasa'])})'),
          const SizedBox(height: 6),
          Row(children: [
            Icon(toB(c['valida_para_emitir']) ? Icons.check_circle : Icons.warning_amber, color: toB(c['valida_para_emitir']) ? Colors.green : Colors.orange),
            const SizedBox(width: 6),
            Text(toB(c['valida_para_emitir']) ? 'Lista para emitir' : 'No válida para emitir'),
          ]),
          for (final a in avisos) Align(alignment: Alignment.centerLeft, child: Text('• $a', style: const TextStyle(fontSize: 12))),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_draftId == null ? 'Nueva factura' : 'Borrador #$_draftId')),
      body: AbsorbPointer(
        absorbing: _busy,
        child: Stack(children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                OptDropdown(label: 'Tipo de comprobante', value: _tipo, options: _tipos, required: true, onChanged: (v) => setState(() {
                      _tipo = v ?? '31';
                      _calc = null;
                    })),
                const SizedBox(height: 12),
                Row(children: [
                  Text('Cliente', style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  TextButton.icon(onPressed: _pickClient, icon: const Icon(Icons.person_search), label: const Text('Elegir')),
                ]),
                AppField(_rnc, 'RNC receptor', type: TextInputType.number, onChanged: (_) => _dirty(),
                    suffix: IconButton(icon: const Icon(Icons.search), onPressed: _lookupRnc),
                    validator: (v) => (_tipo == '31' && (v == null || v.trim().isEmpty)) ? 'Requerido para e-CF 31' : null),
                AppField(_razon, 'Razón social', onChanged: (_) => _dirty(),
                    validator: (v) => (_tipo == '31' && (v == null || v.trim().isEmpty)) ? 'Requerido para e-CF 31' : null),
                AppField(_dir, 'Dirección'),
                const SizedBox(height: 8),
                Row(children: [
                  Text('Ítems (${_items.length})', style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  TextButton.icon(onPressed: () => _editItem(), icon: const Icon(Icons.add), label: const Text('Agregar')),
                ]),
                if (_items.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('Sin ítems todavía.')),
                for (var i = 0; i < _items.length; i++)
                  Card(
                    child: ListTile(
                      title: Text(toS(_items[i]['descripcion'])),
                      subtitle: Text('${toD(_items[i]['cantidad'])} × ${money(toD(_items[i]['precio_unitario']))} · ITBIS ${toD(_items[i]['tasa_itbis']).toStringAsFixed(0)}%'
                          '${toD(_items[i]['descuento']) > 0 ? ' · Dcto ${money(toD(_items[i]['descuento']))}' : ''}'),
                      trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => setState(() {
                            _items.removeAt(i);
                            _calc = null;
                          })),
                      onTap: () => _editItem(i),
                    ),
                  ),
                const SizedBox(height: 8),
                OptDropdown(label: 'Moneda', value: _moneda, options: _monedas, onChanged: (v) => setState(() {
                      _moneda = v ?? 'DOP';
                      _calc = null;
                    })),
                const SizedBox(height: 12),
                OptDropdown(label: 'Tipo de pago', value: _tipoPago, options: _tiposPago, onChanged: (v) => setState(() => _tipoPago = v)),
                const SizedBox(height: 12),
                OptDropdown(label: 'Forma de pago', value: _formaPago, options: _formas, onChanged: (v) => setState(() => _formaPago = v)),
                AppField(_notas, 'Notas', lines: 2),
                const SizedBox(height: 8),
                if (_calc != null) _calcCard(),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: OutlinedButton.icon(onPressed: _calcular, icon: const Icon(Icons.calculate_outlined), label: const Text('Calcular'))),
                  const SizedBox(width: 8),
                  Expanded(child: FilledButton.icon(onPressed: _calc == null ? null : _emitir, icon: const Icon(Icons.send), label: const Text('Emitir'))),
                ]),
                TextButton.icon(onPressed: _guardarBorrador, icon: const Icon(Icons.drafts_outlined), label: const Text('Guardar como borrador')),
                const Text('Se capturará tu ubicación GPS al emitir (obligatoria).', style: TextStyle(fontSize: 12)),
              ]),
            ),
          ),
          if (_busy) const Center(child: CircularProgressIndicator()),
        ]),
      ),
    );
  }
}
