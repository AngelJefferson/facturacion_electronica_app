// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/core.dart';

class CompanyScreen extends StatefulWidget {
  const CompanyScreen({super.key});
  @override
  State<CompanyScreen> createState() => _CompanyScreenState();
}

class _CompanyScreenState extends State<CompanyScreen> {
  final _form = GlobalKey<FormState>();
  static const _keys = ['nombre', 'nombre_comercial', 'direccion', 'telefono', 'correo', 'sitio_web'];
  final Map<String, TextEditingController> _c = {for (final k in _keys) k: TextEditingController()};
  String? _logo;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await ApiClient.i.get('/empresa');
      final e = asMap(r['empresa']).isNotEmpty ? asMap(r['empresa']) : r;
      for (final k in _keys) {
        _c[k]!.text = toS(e[k]);
      }
      _logo = toS(e['logo_url']).isEmpty ? null : toS(e['logo_url']);
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<void> Function() fn) async {
    setState(() => _busy = true);
    try {
      await fn();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    await _run(() async {
      final body = {for (final k in _keys) k: _c[k]!.text.trim()};
      await ApiClient.i.put('/empresa', data: body);
      if (mounted) showSnack(context, 'Empresa guardada');
    });
  }

  Future<void> _pickLogo() => _run(() async {
        final bytes = await MediaUtils.pickCompressed(ImageSource.gallery);
        if (bytes == null) return;
        final r = await ApiClient.i.upload('/empresa/logo', FormData.fromMap({'logo': MultipartFile.fromBytes(bytes, filename: 'logo.jpg')}));
        await _load();
        if (mounted) showSnack(context, toS(r['mensaje'], 'Logo actualizado'));
      });

  Future<void> _deleteLogo() => _run(() async {
        await ApiClient.i.delete('/empresa/logo');
        await _load();
      });

  Future<void> _deleteCompany() async {
    if (!await confirmDialog(context, 'Eliminar empresa', 'Se borrará la configuración de tu empresa. ¿Continuar?')) return;
    await _run(() async {
      await ApiClient.i.delete('/empresa');
      await _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi empresa')),
      body: _loading
          ? const Loading()
          : _error != null
              ? ErrorState(_error!, onRetry: _load)
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _form,
                    child: Column(children: [
                      Container(
                        height: 110,
                        width: double.infinity,
                        decoration: BoxDecoration(border: Border.all(color: Theme.of(context).colorScheme.outline), borderRadius: BorderRadius.circular(12)),
                        child: _logo == null ? const Center(child: Text('Sin logo')) : NetImage(_logo, fit: BoxFit.contain),
                      ),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        TextButton.icon(onPressed: _busy ? null : _pickLogo, icon: const Icon(Icons.upload), label: const Text('Subir logo')),
                        if (_logo != null) TextButton.icon(onPressed: _busy ? null : _deleteLogo, icon: const Icon(Icons.delete_outline), label: const Text('Quitar')),
                      ]),
                      AppField(_c['nombre']!, 'Razón social', required: true),
                      AppField(_c['nombre_comercial']!, 'Nombre comercial'),
                      AppField(_c['direccion']!, 'Dirección'),
                      AppField(_c['telefono']!, 'Teléfono', type: TextInputType.phone),
                      AppField(_c['correo']!, 'Correo', type: TextInputType.emailAddress,
                          validator: (v) => (v != null && v.isNotEmpty && !v.contains('@')) ? 'Correo inválido' : null),
                      AppField(_c['sitio_web']!, 'Sitio web', type: TextInputType.url),
                      const SizedBox(height: 8),
                      SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : _save, child: _busy ? const CircularProgressIndicator() : const Text('Guardar'))),
                      TextButton(onPressed: _busy ? null : _deleteCompany, child: const Text('Eliminar configuración')),
                    ]),
                  ),
                ),
    );
  }
}
