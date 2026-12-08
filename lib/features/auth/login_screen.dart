// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';
import 'register_screen.dart';
import 'reset_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  bool _busy = false;
  bool _hide = true;

  @override
  void dispose() {
    _correo.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      await context.read<AuthProvider>().login(_correo.text.trim(), _clave.text);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _go(Widget w) async {
    final r = await Navigator.push<Map<String, String>>(context, MaterialPageRoute(builder: (_) => w));
    if (r != null) {
      _correo.text = r['correo'] ?? '';
      _clave.text = r['clave'] ?? '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: Column(children: [
                  Image.asset('assets/images/logo_placeholder.png', height: 72),
                  const SizedBox(height: 12),
                  Text('Facturación Electrónica', style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  const Text('DGII · TesteCF'),
                  const SizedBox(height: 24),
                  AppField(_correo, 'Correo', type: TextInputType.emailAddress, validator: (v) {
                    if (v == null || !v.contains('@')) return 'Correo inválido';
                    return null;
                  }),
                  AppField(_clave, 'Clave', obscure: _hide, required: true,
                      suffix: IconButton(
                          icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => _hide = !_hide))),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _busy ? null : _login,
                      child: _busy
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Iniciar sesión'),
                    ),
                  ),
                  TextButton(onPressed: () => _go(const ResetScreen()), child: const Text('¿Olvidaste tu clave?')),
                  TextButton(onPressed: () => _go(const RegisterScreen()), child: const Text('Crear cuenta')),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
