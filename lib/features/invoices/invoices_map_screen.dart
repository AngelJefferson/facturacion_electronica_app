// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/core.dart';
import 'invoice_detail_screen.dart';

class InvoicesMapScreen extends StatefulWidget {
  final LatLng? focus;
  const InvoicesMapScreen({super.key, this.focus});
  @override
  State<InvoicesMapScreen> createState() => _InvoicesMapScreenState();
}

class _InvoicesMapScreenState extends State<InvoicesMapScreen> {
  final MapController _map = MapController();
  LatLng? _me;
  List<Map<String, dynamic>> _facturas = [];
  bool _loading = true;
  String? _error;
  double _km = 20;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pos = await LocationUtils.current();
      _me = LatLng(pos.latitude, pos.longitude);
      final r = await ApiClient.i.get('/facturas/cercanas', query: {
        'latitud': pos.latitude,
        'longitud': pos.longitude,
        'km': _km,
        'limite': 100,
      });
      if (mounted) setState(() => _facturas = extractList(r, 'facturas'));
      final c = widget.focus ?? _me!;
      _map.move(c, widget.focus != null ? 15 : 12);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _show(Map<String, dynamic> f) {
    showModalBottomSheet(
      context: context,
      builder: (c) => SafeArea(
        child: ListTile(
          title: Text('${toS(f['ncf'], 'Sin NCF')} · ${money(toD(f['total']))}'),
          subtitle: Text('${toS(asMap(f['receptor'])['razon_social'], 'Consumidor final')}\n${fmtDate(f['fecha_emision'])}'),
          isThreeLine: true,
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.pop(c);
            Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceDetailScreen(id: toI(f['id']))));
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[];
    for (final f in _facturas) {
      final u = asMap(f['ubicacion']);
      final lat = toD(u['latitud'], double.nan);
      final lng = toD(u['longitud'], double.nan);
      if (lat.isNaN || lng.isNaN) continue;
      markers.add(Marker(
        point: LatLng(lat, lng),
        width: 40,
        height: 40,
        child: GestureDetector(onTap: () => _show(f), child: const Icon(Icons.location_on, color: Colors.red, size: 40)),
      ));
    }
    if (_me != null) {
      markers.add(Marker(point: _me!, width: 24, height: 24, child: const Icon(Icons.my_location, color: Colors.blue)));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Mapa de facturas'), actions: [
        PopupMenuButton<double>(
          icon: const Icon(Icons.radar),
          tooltip: 'Radio',
          onSelected: (v) {
            _km = v;
            _load();
          },
          itemBuilder: (_) => [5.0, 20.0, 50.0, 200.0].map((k) => PopupMenuItem(value: k, child: Text('${k.toInt()} km'))).toList(),
        ),
      ]),
      body: Stack(children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(initialCenter: widget.focus ?? const LatLng(18.4861, -69.9312), initialZoom: 11),
          children: [
            TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.example.facturacion_electronica_app'),
            MarkerLayer(markers: markers),
          ],
        ),
        if (_loading) const Center(child: CircularProgressIndicator()),
        if (_error != null) Positioned(top: 8, left: 8, right: 8, child: Card(child: Padding(padding: const EdgeInsets.all(8), child: Text(_error!)))),
        if (!_loading && _error == null && markers.length <= 1)
          const Positioned(bottom: 16, left: 16, right: 16, child: Card(child: Padding(padding: EdgeInsets.all(12), child: Text('No hay facturas con ubicación en este radio.')))),
      ]),
    );
  }
}
