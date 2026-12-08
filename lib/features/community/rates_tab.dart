// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import '../../core/core.dart';

class RatesTab extends StatefulWidget {
  const RatesTab({super.key});
  @override
  State<RatesTab> createState() => _RatesTabState();
}

class _RatesTabState extends State<RatesTab> {
  List<Map<String, dynamic>> _tasas = [];
  bool _loading = true;
  String? _error;
  final _monto = TextEditingController(text: '100');
  String _de = 'USD';
  String _a = 'DOP';
  String? _resultado;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _monto.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await ApiClient.i.get('/tasas');
      if (mounted) setState(() => _tasas = extractList(r, 'tasas'));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Opt> get _opts {
    final codes = <String>{'DOP', ..._tasas.map((t) => toS(t['moneda'])).where((m) => m.isNotEmpty)};
    return codes.map((c) => Opt(c, c)).toList();
  }

  Future<void> _convert() async {
    final m = double.tryParse(_monto.text.replaceAll(',', ''));
    if (m == null || m <= 0) {
      showSnack(context, 'Monto inválido');
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await ApiClient.i.get('/tasas', query: {'monto': m, 'de': _de, 'a': _a});
      final c = asMap(r['conversion']);
      if (mounted) setState(() => _resultado = '${m.toStringAsFixed(2)} $_de = ${toD(c['resultado']).toStringAsFixed(2)} $_a  (tasa ${toS(c['tasa'])})');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Loading();
    if (_error != null) return ErrorState(_error!, onRetry: _load);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Conversor de monedas', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        TextField(controller: _monto, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Monto')),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: OptDropdown(label: 'De', value: _de, options: _opts, onChanged: (v) => setState(() => _de = v ?? _de))),
          IconButton(icon: const Icon(Icons.swap_horiz), onPressed: () => setState(() {
                final t = _de;
                _de = _a;
                _a = t;
              })),
          Expanded(child: OptDropdown(label: 'A', value: _a, options: _opts, onChanged: (v) => setState(() => _a = v ?? _a))),
        ]),
        const SizedBox(height: 8),
        FilledButton(onPressed: _busy ? null : _convert, child: _busy ? const CircularProgressIndicator() : const Text('Convertir')),
        if (_resultado != null) Padding(padding: const EdgeInsets.all(12), child: Text(_resultado!, style: Theme.of(context).textTheme.titleMedium)),
        const Divider(height: 32),
        Text('Tasas del día (base DOP)', style: Theme.of(context).textTheme.titleMedium),
        for (final t in _tasas)
          ListTile(
            dense: true,
            title: Text('${toS(t['moneda'])} · ${toS(t['nombre'])}'),
            subtitle: Text('1 = RD\$ ${toD(t['dop_por_unidad']).toStringAsFixed(4)}'),
            trailing: Text('RD\$1 = ${toD(t['unidad_por_dop']).toStringAsFixed(4)}'),
          ),
      ]),
    );
  }
}
