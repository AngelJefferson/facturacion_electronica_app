// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';

class ChangePasswordScreen extends StatefulWidget {
  /// true = viene de una clave temporal; no se puede salir sin cambiarla.
  final bool forced;
  const ChangePasswordScreen({super.key, this.forced = false});
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _nueva2 = TextEditingController();
  bool _busy = false;

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      await context.read<AuthProvider>().changePassword(
          actual: widget.forced ? null : _actual.text, nueva: _nueva.text);
      if (!mounted) return;
      showSnack(context, 'Clave actualizada');
      if (!widget.forced) Navigator.pop(context);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !widget.forced,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.forced ? 'Crea tu nueva clave' : 'Cambiar clave'),
          automaticallyImplyLeading: !widget.forced,
          actions: [
            if (widget.forced)
              TextButton(onPressed: () => context.read<AuthProvider>().logout(), child: const Text('Salir')),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _form,
            child: Column(children: [
              if (widget.forced)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text('Entraste con una clave temporal. Debes definir una clave nueva para continuar.'),
                )
              else
                AppField(_actual, 'Clave actual', obscure: true, required: true),
              AppField(_nueva, 'Clave nueva', obscure: true,
                  validator: (v) => (v == null || v.length < 6) ? 'Mínimo 6 caracteres' : null),
              AppField(_nueva2, 'Confirmar clave nueva', obscure: true,
                  validator: (v) => v != _nueva.text ? 'Las claves no coinciden' : null),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                    onPressed: _busy ? null : _save,
                    child: _busy ? const CircularProgressIndicator() : const Text('Guardar')),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
