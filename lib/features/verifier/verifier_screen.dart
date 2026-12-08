// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/core.dart';
import '../invoices/invoice_detail_screen.dart';

class VerifierScreen extends StatefulWidget {
  const VerifierScreen({super.key});
  @override
  State<VerifierScreen> createState() => _VerifierScreenState();
}

class _VerifierScreenState extends State<VerifierScreen> {
  final _ncf = TextEditingController();
  final MobileScannerController _scanner = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates);
  bool _scanning = false;
  bool _busy = false;
  Map<String, dynamic>? _res;

  @override
  void dispose() {
    _scanner.dispose();
    _ncf.dispose();
    super.dispose();
  }

  Future<void> _verify({String? qr, String? ncf}) async {
    setState(() {
      _busy = true;
      _scanning = false;
      _res = null;
    });
    try {
      final r = await ApiClient.i.get('/facturas/verificar', query: {if (qr != null) 'qr': qr, if (ncf != null) 'ncf': ncf});
      if (mounted) setState(() => _res = r);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _result() {
    final r = _res!;
    final ok = toB(r['encontrada']) && toB(r['valida']);
    final co = asMap(r['coincidencias']);
    final f = asMap(r['factura']);
    return Card(
      color: ok ? Colors.green.withOpacity(0.15) : Colors.red.withOpacity(0.12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(ok ? Icons.verified : Icons.gpp_bad, color: ok ? Colors.green : Colors.red, size: 32),
            const SizedBox(width: 8),
            Expanded(child: Text(toS(r['mensaje'], ok ? 'Factura válida' : 'No se pudo validar'), style: Theme.of(context).textTheme.titleMedium)),
          ]),
          const SizedBox(height: 8),
          Text('NCF: ${toS(r['ncf'], '-')}'),
          Text('Encontrada: ${toB(r['encontrada']) ? 'Sí' : 'No'} · Válida: ${toB(r['valida']) ? 'Sí' : 'No'}'),
          if (co.isNotEmpty) ...[
            const SizedBox(height: 6),
            const Text('Coincidencias:', style: TextStyle(fontWeight: FontWeight.bold)),
            for (final e in co.entries) Text('• ${e.key}: ${e.value}'),
          ],
          if (toB(r['es_mia'])) const Text('Esta factura fue emitida por tu cuenta.'),
          Wrap(spacing: 8, children: [
            if (toS(r['consulta_dgii_url']).isNotEmpty)
              TextButton(onPressed: () => launchUrl(Uri.parse(toS(r['consulta_dgii_url'])), mode: LaunchMode.externalApplication), child: const Text('Consultar en DGII')),
            if (toB(r['es_mia']) && f['id'] != null)
              TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceDetailScreen(id: toI(f['id'])))), child: const Text('Ver factura')),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verificar factura')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        FilledButton.icon(
          onPressed: _busy ? null : () => setState(() => _scanning = !_scanning),
          icon: Icon(_scanning ? Icons.close : Icons.qr_code_scanner),
          label: Text(_scanning ? 'Cerrar cámara' : 'Escanear código QR'),
        ),
        if (_scanning)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: SizedBox(
              height: 280,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: MobileScanner(
                  controller: _scanner,
                  onDetect: (cap) {
                    if (_busy) return;
                    final v = cap.barcodes.isEmpty ? null : cap.barcodes.first.rawValue;
                    if (v != null && v.isNotEmpty) _verify(qr: v);
                  },
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        const Text('o ingresa el NCF / e-NCF'),
        AppField(_ncf, 'NCF (ej. E310000000001)'),
        OutlinedButton.icon(
          onPressed: _busy
              ? null
              : () {
                  final v = _ncf.text.trim();
                  if (v.isEmpty) {
                    showSnack(context, 'Escribe un NCF.');
                    return;
                  }
                  _verify(ncf: v);
                },
          icon: const Icon(Icons.search),
          label: const Text('Verificar NCF'),
        ),
        const SizedBox(height: 16),
        if (_busy) const Loading(),
        if (_res != null) _result(),
      ]),
    );
  }
}
