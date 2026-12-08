// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import '../../core/core.dart';
import 'pickers.dart';

/// Nota de Crédito (e-CF 34) o Nota de Débito (e-CF 33) sobre una factura.
class NoteScreen extends StatefulWidget {
  final int facturaId;
  final bool credito;
  const NoteScreen({super.key, required this.facturaId, required this.credito});
  @override
  State<NoteScreen> createState() => _NoteScreenState();
}

class _NoteScreenState extends State<NoteScreen> {
  final _form = GlobalKey<FormState>();
  final _motivo = TextEditingController();
  late String _codigo;
  final List<Map<String, dynamic>> _items = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _codigo = widget.credito ? '1' : '2';
  }

  List<Opt> get _codigos => widget.credito
      ? const [Opt('1', '1 · Anulación total'), Opt('2', '2 · Corrección de texto'), Opt('3', '3 · Corrección de montos')]
      : const [Opt('2', '2 · Corrección de texto'), Opt('3', '3 · Corrección de montos')];

  Future<void> _send() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (!widget.credito && _items.isEmpty) {
      showSnack(context, 'La nota de débito requiere al menos un ítem.');
      return;
    }
    setState(() => _busy = true);
    try {
      final pos = await LocationUtils.current();
      final body = {
        'codigo_modificacion': int.parse(_codigo),
        if (_motivo.text.trim().isNotEmpty) 'motivo': _motivo.text.trim(),
        if (_items.isNotEmpty) 'items': _items,
        'latitud': pos.latitude,
        'longitud': pos.longitude,
      };
      final r = await ApiClient.i.post('/facturas/${widget.facturaId}/${widget.credito ? 'nota-credito' : 'nota-debito'}', data: body);
      if (!mounted) return;
      showSnack(context, toS(r['mensaje'], 'Nota emitida'));
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.credito ? 'Nota de crédito (34)' : 'Nota de débito (33)')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            OptDropdown(label: 'Código de modificación', value: _codigo, options: _codigos, onChanged: (v) => setState(() => _codigo = v ?? _codigo)),
            AppField(_motivo, 'Motivo', lines: 2, required: true),
            Row(children: [
              Text(widget.credito ? 'Ítems (opcional)' : 'Ítems', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              TextButton.icon(
                  onPressed: () async {
                    final it = await showItemEditor(context);
                    if (it != null) setState(() => _items.add(it));
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar')),
            ]),
            for (var i = 0; i < _items.length; i++)
              ListTile(
                title: Text(toS(_items[i]['descripcion'])),
                subtitle: Text('${toD(_items[i]['cantidad'])} × ${money(toD(_items[i]['precio_unitario']))}'),
                trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => setState(() => _items.removeAt(i))),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: _busy ? null : _send, child: _busy ? const CircularProgressIndicator() : const Text('Emitir nota')),
            ),
            const Text('Se capturará tu ubicación GPS (obligatoria).', style: TextStyle(fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}
