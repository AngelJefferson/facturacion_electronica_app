// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';

class ClientFormScreen extends StatefulWidget {
  final Map<String, dynamic>? client;
  const ClientFormScreen({super.key, this.client});
  @override
  State<ClientFormScreen> createState() => _ClientFormScreenState();
}

class _ClientFormScreenState extends State<ClientFormScreen> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _c;
  String? _provincia;
  String? _municipio;
  List<Opt> _provincias = [];
  List<Opt> _municipios = [];
  bool _busy = false;
  String? _rncInfo;

  static const _fields = ['nombre', 'rnc', 'nombre_comercial', 'telefono', 'correo', 'direccion', 'notas'];

  @override
  void initState() {
    super.initState();
    final cl = widget.client ?? {};
    _c = {for (final f in _fields) f: TextEditingController(text: toS(cl[f]))};
    _provincia = toS(cl['provincia']).isEmpty ? null : toS(cl['provincia']);
    _municipio = toS(cl['municipio']).isEmpty ? null : toS(cl['municipio']);
    _loadProv();
  }

  Future<void> _loadProv() async {
    final cat = context.read<CatalogosProvider>();
    final p = await cat.options('provincias');
    if (!mounted) return;
    setState(() => _provincias = p);
    if (_provincia != null) _loadMun();
  }

  Future<void> _loadMun() async {
    if (_provincia == null) return;
    final m = await context.read<CatalogosProvider>().options('municipios', provincia: _provincia);
    if (mounted) setState(() => _municipios = m);
  }

  Future<void> _lookupRnc() async {
    final rnc = _c['rnc']!.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (rnc.length != 9 && rnc.length != 11) {
      showSnack(context, 'El RNC debe tener 9 dígitos (o cédula de 11).');
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await ApiClient.i.get('/rnc/$rnc');
      final k = asMap(r['contribuyente']);
      setState(() {
        _c['nombre']!.text = toS(k['nombre']);
        _c['nombre_comercial']!.text = toS(k['nombre_comercial']);
        _rncInfo = 'Estado: ${toS(k['estado'], '-')} · Facturador electrónico: ${toB(k['facturador_electronico']) ? 'Sí' : 'No'}'
            '\n${toS(k['actividad_economica'])}';
      });
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    final body = <String, dynamic>{};
    _c.forEach((k, v) {
      if (v.text.trim().isNotEmpty) body[k] = v.text.trim();
    });
    if (_provincia != null) body['provincia'] = _provincia;
    if (_municipio != null) body['municipio'] = _municipio;
    try {
      if (widget.client == null) {
        await ApiClient.i.post('/clientes', data: body);
      } else {
        await ApiClient.i.put('/clientes/${widget.client!['id']}', data: body);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.client == null ? 'Nuevo cliente' : 'Editar cliente')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child: Column(children: [
            AppField(_c['rnc']!, 'RNC / Cédula', type: TextInputType.number,
                suffix: IconButton(icon: const Icon(Icons.search), tooltip: 'Consultar RNC', onPressed: _busy ? null : _lookupRnc)),
            if (_rncInfo != null)
              Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(_rncInfo!, style: Theme.of(context).textTheme.bodySmall))),
            AppField(_c['nombre']!, 'Nombre / Razón social', required: true),
            AppField(_c['nombre_comercial']!, 'Nombre comercial'),
            AppField(_c['telefono']!, 'Teléfono', type: TextInputType.phone),
            AppField(_c['correo']!, 'Correo', type: TextInputType.emailAddress,
                validator: (v) => (v != null && v.isNotEmpty && !v.contains('@')) ? 'Correo inválido' : null),
            AppField(_c['direccion']!, 'Dirección'),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: OptDropdown(label: 'Provincia', value: _provincia, options: _provincias, onChanged: (v) {
                setState(() {
                  _provincia = v;
                  _municipio = null;
                  _municipios = [];
                });
                _loadMun();
              }),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: OptDropdown(label: 'Municipio', value: _municipio, options: _municipios, onChanged: (v) => setState(() => _municipio = v)),
            ),
            AppField(_c['notas']!, 'Notas', lines: 3),
            const SizedBox(height: 12),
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
