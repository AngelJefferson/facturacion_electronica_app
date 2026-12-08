// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';

class ResetScreen extends StatefulWidget {
  const ResetScreen({super.key});
  @override
  State<ResetScreen> createState() => _ResetScreenState();
}

class _ResetScreenState extends State<ResetScreen> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  bool _busy = false;
  String? _temp;

  Future<void> _reset() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      final t = await context.read<AuthProvider>().reset(_correo.text.trim());
      if (mounted) setState(() => _temp = t);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Restablecer clave')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child: Column(children: [
            AppField(_correo, 'Correo', type: TextInputType.emailAddress,
                validator: (v) => (v == null || !v.contains('@')) ? 'Correo inválido' : null),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                  onPressed: _busy ? null : _reset,
                  child: _busy ? const CircularProgressIndicator() : const Text('Generar clave temporal')),
            ),
            if (_temp != null) ...[
              const SizedBox(height: 24),
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    const Text('Tu clave temporal es:'),
                    const SizedBox(height: 8),
                    SelectableText(_temp!,
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontFamily: 'monospace')),
                    TextButton.icon(
                      icon: const Icon(Icons.copy),
                      label: const Text('Copiar'),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _temp!));
                        showSnack(context, 'Copiada');
                      },
                    ),
                    const Text('Inicia sesión con ella; se te pedirá crear una clave nueva obligatoriamente.',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, {'correo': _correo.text.trim(), 'clave': _temp!}),
                      child: const Text('Ir a iniciar sesión'),
                    ),
                  ]),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
