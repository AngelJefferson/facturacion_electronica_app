// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _apellido = TextEditingController();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  final _clave2 = TextEditingController();
  bool _busy = false;

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      final msg = await context.read<AuthProvider>().register({
        'correo': _correo.text.trim(),
        'clave': _clave.text,
        'nombre': _nombre.text.trim(),
        'apellido': _apellido.text.trim(),
      });
      if (!mounted) return;
      showSnack(context, msg);
      Navigator.pop(context, {'correo': _correo.text.trim(), 'clave': _clave.text});
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child: Column(children: [
            AppField(_nombre, 'Nombre', required: true),
            AppField(_apellido, 'Apellido', required: true),
            AppField(_correo, 'Correo', type: TextInputType.emailAddress,
                validator: (v) => (v == null || !v.contains('@')) ? 'Correo inválido' : null),
            AppField(_clave, 'Clave', obscure: true,
                validator: (v) => (v == null || v.length < 6) ? 'Mínimo 6 caracteres' : null),
            AppField(_clave2, 'Confirmar clave', obscure: true,
                validator: (v) => v != _clave.text ? 'Las claves no coinciden' : null),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                  onPressed: _busy ? null : _save,
                  child: _busy ? const CircularProgressIndicator() : const Text('Registrarme')),
            ),
          ]),
        ),
      ),
    );
  }
}
