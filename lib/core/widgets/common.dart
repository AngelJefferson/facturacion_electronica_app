// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../network/api_exceptions.dart';
import '../../features/auth/auth_provider.dart';

void showSnack(BuildContext c, String m) {
  if (!c.mounted) return;
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
}

void showError(BuildContext c, Object e) {
  if (e is ApiException) {
    if (e.handled) return; // ya mostrado por el interceptor (401/429)
    showSnack(c, e.message);
  } else {
    showSnack(c, 'Error inesperado: $e');
  }
}

Future<bool> confirmDialog(BuildContext c, String title, String msg) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (d) => AlertDialog(
      title: Text(title),
      content: Text(msg),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Aceptar')),
      ],
    ),
  );
  return r == true;
}

String absUrl(String u) =>
    u.startsWith('http') ? u : Uri.parse(AppConfig.baseUrl).resolve(u).toString();

class Loading extends StatelessWidget {
  const Loading({super.key});
  @override
  Widget build(BuildContext context) =>
      const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
}

class EmptyState extends StatelessWidget {
  final String text;
  final IconData icon;
  const EmptyState(this.text, {super.key, this.icon = Icons.inbox_outlined});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
          ]),
        ),
      );
}

class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const ErrorState(this.message, {super.key, this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.error_outline, size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              FilledButton.tonal(onPressed: onRetry, child: const Text('Reintentar')),
            ],
          ]),
        ),
      );
}

/// Imagen de red; solo envía Authorization si el host es el del API.
class NetImage extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  const NetImage(this.url, {super.key, this.width, this.height, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return SizedBox(width: width, height: height, child: const Icon(Icons.image_not_supported_outlined));
    }
    final full = absUrl(url!);
    final sameHost = Uri.parse(full).host == Uri.parse(AppConfig.baseUrl).host;
    final token = context.read<AuthProvider>().token;
    return Image.network(
      full,
      width: width,
      height: height,
      fit: fit,
      headers: sameHost ? {'Authorization': token ?? AppConfig.matriculaCapitan} : null,
      errorBuilder: (_, __, ___) =>
          SizedBox(width: width, height: height, child: const Icon(Icons.broken_image_outlined)),
    );
  }
}

class Opt {
  final String value;
  final String label;
  const Opt(this.value, this.label);
}

/// Dropdown con opciones; si no hay opciones cae a un campo de texto.
class OptDropdown extends StatelessWidget {
  final String label;
  final String? value;
  final List<Opt> options;
  final ValueChanged<String?> onChanged;
  final bool required;
  const OptDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.required = false,
  });

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) {
      return TextFormField(
        initialValue: value,
        decoration: InputDecoration(labelText: label),
        onChanged: onChanged,
        validator: required ? (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null : null,
      );
    }
    return DropdownButtonFormField<String>(
      value: options.any((o) => o.value == value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: options
          .map((o) => DropdownMenuItem(value: o.value, child: Text(o.label, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: onChanged,
      validator: required ? (v) => v == null ? 'Requerido' : null : null,
    );
  }
}

class AppField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool required;
  final TextInputType? type;
  final int lines;
  final bool obscure;
  final Widget? suffix;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final String? hint;
  const AppField(
    this.controller,
    this.label, {
    super.key,
    this.required = false,
    this.type,
    this.lines = 1,
    this.obscure = false,
    this.suffix,
    this.validator,
    this.onChanged,
    this.hint,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: TextFormField(
          controller: controller,
          keyboardType: type,
          maxLines: obscure ? 1 : lines,
          obscureText: obscure,
          onChanged: onChanged,
          decoration: InputDecoration(labelText: required ? '$label *' : label, suffixIcon: suffix, hintText: hint),
          validator: validator ??
              (required ? (v) => (v == null || v.trim().isEmpty) ? 'Campo requerido' : null : null),
        ),
      );
}

Widget estadoChip(String estado) {
  final s = estado.toLowerCase();
  Color c = Colors.blueGrey;
  if (s.contains('rechaz')) {
    c = Colors.red;
  } else if (s.contains('obs') || s.contains('condic')) {
    c = Colors.orange;
  } else if (s.contains('acept')) {
    c = Colors.green;
  } else if (s.contains('env') || s.contains('proces')) {
    c = Colors.blue;
  }
  return Chip(
    label: Text(estado.isEmpty ? 'Sin estado' : estado, style: const TextStyle(color: Colors.white, fontSize: 12)),
    backgroundColor: c,
    visualDensity: VisualDensity.compact,
    padding: EdgeInsets.zero,
  );
}
