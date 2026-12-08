// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';
import 'change_password_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _busy = false;

  Future<void> _pickPhoto(ImageSource src) async {
    setState(() => _busy = true);
    try {
      final bytes = await MediaUtils.pickCompressed(src);
      if (bytes == null) return;
      await ApiClient.i.upload('/auth/me/foto',
          FormData.fromMap({'foto': MultipartFile.fromBytes(bytes, filename: 'foto.jpg')}));
      if (!mounted) return;
      await context.read<AuthProvider>().refreshUser();
      if (mounted) showSnack(context, 'Foto actualizada');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deletePhoto() async {
    setState(() => _busy = true);
    try {
      await ApiClient.i.delete('/auth/me/foto');
      if (!mounted) return;
      await context.read<AuthProvider>().refreshUser();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _photoMenu() {
    showModalBottomSheet(
      context: context,
      builder: (c) => SafeArea(
        child: Wrap(children: [
          ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Tomar foto'),
              onTap: () {
                Navigator.pop(c);
                _pickPhoto(ImageSource.camera);
              }),
          ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Elegir de la galería'),
              onTap: () {
                Navigator.pop(c);
                _pickPhoto(ImageSource.gallery);
              }),
          ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Quitar foto'),
              onTap: () {
                Navigator.pop(c);
                _deletePhoto();
              }),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AuthProvider>();
    final u = a.user;
    final foto = toS(u['foto_url']);
    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(
          child: Stack(alignment: Alignment.bottomRight, children: [
            ClipOval(
                child: SizedBox(
                    width: 110,
                    height: 110,
                    child: foto.isEmpty ? const CircleAvatar(child: Icon(Icons.person, size: 56)) : NetImage(foto))),
            IconButton.filled(onPressed: _busy ? null : _photoMenu, icon: const Icon(Icons.edit, size: 18)),
          ]),
        ),
        if (_busy) const LinearProgressIndicator(),
        const SizedBox(height: 16),
        Center(child: Text('${toS(u['nombre'])} ${toS(u['apellido'])}', style: Theme.of(context).textTheme.titleLarge)),
        Center(child: Text(toS(u['correo']))),
        const SizedBox(height: 16),
        Card(
          child: Column(children: [
            ListTile(leading: const Icon(Icons.badge_outlined), title: const Text('Matrícula'), subtitle: Text(toS(u['matricula'], '-'))),
            ListTile(leading: const Icon(Icons.event), title: const Text('Registrado'), subtitle: Text(fmtDate(u['creado']))),
            ListTile(leading: const Icon(Icons.login), title: const Text('Último acceso'), subtitle: Text(fmtDate(u['ultimo_login']))),
          ]),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.lock_reset),
          label: const Text('Cambiar clave'),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChangePasswordScreen())),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          icon: const Icon(Icons.logout),
          label: const Text('Cerrar sesión'),
          onPressed: () async {
            if (await confirmDialog(context, 'Cerrar sesión', '¿Deseas salir?')) {
              if (!context.mounted) return;
              Navigator.of(context).popUntil((r) => r.isFirst);
              await context.read<AuthProvider>().logout();
            }
          },
        ),
      ]),
    );
  }
}
