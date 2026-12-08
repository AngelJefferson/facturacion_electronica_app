// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/core.dart';
import 'invoices_map_screen.dart';
import 'note_screen.dart';
import 'pickers.dart';

class InvoiceDetailScreen extends StatefulWidget {
  final int id;
  final bool poll;
  const InvoiceDetailScreen({super.key, required this.id, this.poll = false});
  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  Map<String, dynamic>? _f;
  Map<String, dynamic>? _estado;
  String? _error;
  String? _pollMsg;
  bool _loading = true;
  bool _polling = false;
  bool _inFlight = false;
  bool _busy = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load().then((_) {
      if (mounted) _startPolling();
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // evita fugas / llamadas infinitas
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final r = await ApiClient.i.get('/facturas/${widget.id}');
      if (mounted) setState(() {
            _f = asMap(r['factura']);
            _error = null;
          });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startPolling() {
    _timer?.cancel();
    setState(() {
      _polling = true;
      _pollMsg = null;
    });
    _tick();
    _timer = Timer.periodic(const Duration(seconds: AppConfig.pollSeconds), (_) => _tick());
  }

  void _stopPolling() {
    _timer?.cancel();
    _timer = null;
    if (mounted) setState(() => _polling = false);
  }

  Future<void> _tick() async {
    if (_inFlight || !mounted) return;
    _inFlight = true;
    try {
      final r = await ApiClient.i.get('/facturas/${widget.id}/estado');
      if (!mounted) return;
      setState(() => _estado = r);
      if (toB(r['es_final'])) {
        _stopPolling();
        await _load(silent: true);
      }
    } on ApiException catch (e) {
      _stopPolling(); // nunca reintentar en bucle (incl. 429)
      if (mounted) {
        setState(() => _pollMsg = e.message);
        showError(context, e);
      }
    } finally {
      _inFlight = false;
    }
  }

  Future<File> _pdfFile() async {
    final bytes = await ApiClient.i.bytes('/facturas/${widget.id}/pdf');
    final dir = await getTemporaryDirectory();
    final name = toS(_f?['ncf'], 'factura_${widget.id}').replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final file = File('${dir.path}/$name.pdf');
    await file.writeAsBytes(bytes);
    return file;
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

  Future<void> _openPdf() => _run(() async {
        final f = await _pdfFile();
        final r = await OpenFilex.open(f.path);
        if (r.type != ResultType.done && mounted) showSnack(context, 'No hay visor de PDF. Usa Compartir PDF.');
      });

  Future<void> _sharePdf() => _run(() async {
        final f = await _pdfFile();
        await Share.shareXFiles([XFile(f.path)], text: 'Factura ${toS(_f?['ncf'])}');
      });

  Future<void> _shareLink() => _run(() async {
        final r = await ApiClient.i.post('/facturas/${widget.id}/compartir');
        if (!mounted) return;
        final url = toS(r['url']);
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Compartir factura'),
            content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              SelectableText(url),
              const SizedBox(height: 8),
              Text('Válido por ${toS(r['horas'], '?')} horas (expira ${fmtDate(r['expira'])})', style: const TextStyle(fontSize: 12)),
            ]),
            actions: [
              TextButton(onPressed: () => Clipboard.setData(ClipboardData(text: url)), child: const Text('Copiar')),
              if (toS(r['mailto_url']).isNotEmpty)
                TextButton(onPressed: () => launchUrl(Uri.parse(toS(r['mailto_url']))), child: const Text('Correo')),
              if (toS(r['whatsapp_url']).isNotEmpty)
                FilledButton(
                    onPressed: () => launchUrl(Uri.parse(toS(r['whatsapp_url'])), mode: LaunchMode.externalApplication),
                    child: const Text('WhatsApp')),
              TextButton(onPressed: () => Share.share(url), child: const Text('Otros')),
            ],
          ),
        );
      });

  Future<void> _upload(Uint8List bytes, String filename, String categoria) async {
    await ApiClient.i.upload(
      '/facturas/${widget.id}/adjuntos',
      FormData.fromMap({'archivo': MultipartFile.fromBytes(bytes, filename: filename), 'categoria': categoria}),
    );
    await _load(silent: true);
    if (mounted) showSnack(context, 'Adjunto subido');
  }

  Future<void> _addPhoto() async {
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Wrap(children: [
          ListTile(leading: const Icon(Icons.photo_camera), title: const Text('Cámara'), onTap: () => Navigator.pop(c, ImageSource.camera)),
          ListTile(leading: const Icon(Icons.photo_library), title: const Text('Galería'), onTap: () => Navigator.pop(c, ImageSource.gallery)),
        ]),
      ),
    );
    if (src == null) return;
    await _run(() async {
      final bytes = await MediaUtils.pickCompressed(src);
      if (bytes != null) await _upload(bytes, 'foto.jpg', 'foto');
    });
  }

  Future<void> _addSignature() async {
    final png = await showSignatureDialog(context);
    if (png == null) return;
    await _run(() => _upload(png, 'firma.png', 'firma'));
  }

  Future<void> _deleteAdjunto(Map<String, dynamic> a) async {
    if (!await confirmDialog(context, 'Eliminar adjunto', '¿Eliminar este archivo?')) return;
    await _run(() async {
      await ApiClient.i.delete('/facturas/${widget.id}/adjuntos/${a['id']}');
      await _load(silent: true);
    });
  }

  void _note(bool credito) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => NoteScreen(facturaId: widget.id, credito: credito)));
    if (ok == true) _load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(toS(_f?['ncf'], 'Factura #${widget.id}'))),
      body: _loading
          ? const Loading()
          : _error != null
              ? ErrorState(_error!, onRetry: _load)
              : _body(),
    );
  }

  Widget _body() {
    final f = _f!;
    final rec = asMap(f['receptor']);
    final ubi = asMap(f['ubicacion']);
    final lat = toD(ubi['latitud'], double.nan);
    final lng = toD(ubi['longitud'], double.nan);
    final hasLoc = !lat.isNaN && !lng.isNaN && !(lat == 0 && lng == 0);
    final estadoTxt = toS(_estado?['nombre_estado'], toS(f['estado_dgii']));
    final adj = asList(f['adjuntos']);
    final items = asList(f['items']);
    final anulada = toB(f['anulada']);
    return AbsorbPointer(
      absorbing: _busy,
      child: ListView(padding: const EdgeInsets.all(12), children: [
        if (_busy) const LinearProgressIndicator(),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(toS(f['tipo_nombre'], 'e-CF ${toS(f['tipo_ecf'])}'), style: Theme.of(context).textTheme.titleMedium)),
                estadoChip(estadoTxt),
              ]),
              if (anulada) const Text('ANULADA', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              SelectableText('NCF: ${toS(f['ncf'], '-')}'),
              Text('Emitida: ${fmtDate(f['fecha_emision'])}'),
              if (toS(f['track_id']).isNotEmpty) Text('Track ID: ${toS(f['track_id'])}'),
              if (_polling) ...[
                const SizedBox(height: 8),
                const LinearProgressIndicator(),
                const Text('Consultando estado en la DGII cada 3 segundos…', style: TextStyle(fontSize: 12)),
              ],
              if (toS(_estado?['mensaje_dgii'], toS(f['mensaje_dgii'])).isNotEmpty) Text(toS(_estado?['mensaje_dgii'], toS(f['mensaje_dgii']))),
              if (toS(_estado?['sugerencia']).isNotEmpty) Text('Sugerencia: ${toS(_estado?['sugerencia'])}', style: const TextStyle(fontStyle: FontStyle.italic)),
              if (!_polling)
                TextButton.icon(onPressed: _startPolling, icon: const Icon(Icons.refresh), label: Text(_pollMsg != null ? 'Reanudar consulta' : 'Actualizar estado')),
              if (_pollMsg != null) Text(_pollMsg!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ]),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(toS(rec['razon_social'], 'Consumidor final')),
            subtitle: Text('${toS(rec['rnc'])}\n${toS(rec['direccion'])}'),
          ),
        ),
        Text('Ítems', style: Theme.of(context).textTheme.titleMedium),
        for (final it in items)
          ListTile(
            dense: true,
            title: Text(toS(it['descripcion'])),
            subtitle: Text('${toD(it['cantidad'])} × ${money(toD(it['precio_unitario']))} · ITBIS ${money(toD(it['itbis']))}'),
            trailing: Text(money(toD(it['subtotal']))),
          ),
        const Divider(),
        _tot('Subtotal', f['subtotal']),
        _tot('ITBIS', f['total_itbis']),
        _tot('TOTAL', f['total'], bold: true),
        if (f['saldo'] != null) _tot('Saldo', f['saldo']),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 4, children: [
          FilledButton.icon(onPressed: _openPdf, icon: const Icon(Icons.picture_as_pdf), label: const Text('Ver PDF')),
          OutlinedButton.icon(onPressed: _sharePdf, icon: const Icon(Icons.ios_share), label: const Text('Enviar PDF')),
          OutlinedButton.icon(onPressed: _shareLink, icon: const Icon(Icons.link), label: const Text('Link / WhatsApp')),
          if (toS(f['qr_url']).isNotEmpty)
            OutlinedButton.icon(onPressed: () => launchUrl(Uri.parse(toS(f['qr_url'])), mode: LaunchMode.externalApplication), icon: const Icon(Icons.qr_code), label: const Text('QR DGII')),
        ]),
        const SizedBox(height: 8),
        if (!anulada && ['31', '32', '44', '45'].contains(toS(f['tipo_ecf'])))
          Wrap(spacing: 8, children: [
            OutlinedButton.icon(onPressed: () => _note(true), icon: const Icon(Icons.remove_circle_outline), label: const Text('Nota de crédito')),
            OutlinedButton.icon(onPressed: () => _note(false), icon: const Icon(Icons.add_circle_outline), label: const Text('Nota de débito')),
          ]),
        if (hasLoc) ...[
          const SizedBox(height: 12),
          Text('Ubicación de emisión', style: Theme.of(context).textTheme.titleMedium),
          SizedBox(
            height: 160,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: FlutterMap(
                options: MapOptions(initialCenter: LatLng(lat, lng), initialZoom: 15, interactionOptions: const InteractionOptions(flags: InteractiveFlag.none)),
                children: [
                  TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.example.facturacion_electronica_app'),
                  MarkerLayer(markers: [Marker(point: LatLng(lat, lng), width: 40, height: 40, child: const Icon(Icons.location_on, color: Colors.red, size: 40))]),
                ],
              ),
            ),
          ),
          TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => InvoicesMapScreen(focus: LatLng(lat, lng)))), child: const Text('Ver en mapa de facturas')),
        ],
        const SizedBox(height: 12),
        Row(children: [
          Text('Adjuntos (${adj.length})', style: Theme.of(context).textTheme.titleMedium),
          const Spacer(),
          IconButton(onPressed: _addPhoto, icon: const Icon(Icons.add_a_photo_outlined), tooltip: 'Foto'),
          IconButton(onPressed: _addSignature, icon: const Icon(Icons.draw_outlined), tooltip: 'Firma'),
        ]),
        for (final a in adj)
          ListTile(
            leading: SizedBox(width: 48, height: 48, child: toS(a['mime']).startsWith('image') ? NetImage(toS(a['url'])) : const Icon(Icons.attach_file)),
            title: Text(toS(a['categoria'], 'adjunto')),
            subtitle: Text(toS(a['descripcion'])),
            trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _deleteAdjunto(a)),
          ),
        if (asList(f['notas_relacionadas']).isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Notas relacionadas', style: Theme.of(context).textTheme.titleMedium),
          for (final n in asList(f['notas_relacionadas']))
            ListTile(
              dense: true,
              leading: const Icon(Icons.description_outlined),
              title: Text('${toS(n['tipo_nombre'], 'Nota ${toS(n['tipo_ecf'])}')} · ${toS(n['ncf'])}'),
              trailing: Text(money(toD(n['total']))),
              onTap: n['id'] == null ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceDetailScreen(id: toI(n['id'])))),
            ),
        ],
        const SizedBox(height: 40),
      ]),
    );
  }

  Widget _tot(String l, dynamic v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 8),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(l, style: TextStyle(fontWeight: bold ? FontWeight.bold : null)),
          Text(money(toD(v)), style: TextStyle(fontWeight: bold ? FontWeight.bold : null)),
        ]),
      );
}
