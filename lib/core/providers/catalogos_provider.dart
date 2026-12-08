import 'package:flutter/foundation.dart';
import '../network/api_client.dart';
import '../utils/json_utils.dart';
import '../widgets/common.dart';

List<Opt> parseOptions(dynamic d) {
  if (d is Map) {
    for (final e in d.entries) {
      if (e.key != 'ok' && e.value is List) return parseOptions(e.value);
    }
    return d.entries
        .where((e) => e.key != 'ok' && (e.value is String || e.value is num))
        .map((e) => Opt(e.key.toString(), e.value.toString()))
        .toList();
  }
  if (d is List) {
    return d.map<Opt>((item) {
      if (item is Map) {
        final v = firstNonEmpty([item['codigo'], item['id'], item['valor'], item['tasa'], item['nombre']]);
        final l = firstNonEmpty([item['nombre'], item['descripcion'], item['label'], item['tasa']], v);
        return Opt(v, l);
      }
      return Opt(item.toString(), item.toString());
    }).where((o) => o.value.isNotEmpty).toList();
  }
  return <Opt>[];
}

class CatalogosProvider extends ChangeNotifier {
  Map<String, dynamic> _raw = {};
  final Map<String, List<Opt>> _cache = {};
  bool loaded = false;

  Future<void> load() async {
    try {
      _raw = await ApiClient.i.get('/catalogos');
      loaded = true;
      await options('tasas_itbis');
      notifyListeners();
    } catch (_) {/* se usan valores por defecto */}
  }

  Future<List<Opt>> options(String name, {String? provincia}) async {
    final key = provincia == null ? name : '$name|$provincia';
    if (_cache.containsKey(key)) return _cache[key]!;
    var res = <Opt>[];
    if (provincia == null) {
      final nested = asMap(_raw['catalogos']);
      final src = _raw[name] ?? nested[name];
      if (src != null) res = parseOptions(src);
    }
    if (res.isEmpty) {
      try {
        final r = await ApiClient.i.get('/catalogos/$name',
            query: provincia == null ? null : {'provincia': provincia});
        res = parseOptions(r[name] ?? r);
      } catch (_) {}
    }
    if (res.isEmpty) res = _fallback(name);
    _cache[key] = res;
    return res;
  }

  List<Opt> _fallback(String name) {
    switch (name) {
      case 'tipos_ecf':
        return const [
          Opt('31', 'e-CF 31 · Crédito Fiscal'),
          Opt('32', 'e-CF 32 · Consumo'),
          Opt('44', 'e-CF 44 · Regímenes Especiales'),
          Opt('45', 'e-CF 45 · Gubernamental'),
        ];
      case 'tipos_pago':
        return const [Opt('1', 'Contado'), Opt('2', 'Crédito')];
      case 'formas_pago':
        return const [Opt('1', 'Efectivo'), Opt('2', 'Cheque/Transferencia'), Opt('3', 'Tarjeta')];
      case 'monedas':
        return const [Opt('DOP', 'DOP · Peso dominicano'), Opt('USD', 'USD · Dólar'), Opt('EUR', 'EUR · Euro')];
      case 'bien_servicio':
        return const [Opt('1', 'Bien'), Opt('2', 'Servicio')];
      default:
        return <Opt>[];
    }
  }

  /// Tasas de ITBIS numéricas (por defecto 18, 16, 0).
  List<double> get itbisRates {
    final opts = _cache['tasas_itbis'] ?? <Opt>[];
    final out = <double>[];
    for (final o in opts) {
      final m = RegExp(r'(\d+(\.\d+)?)').firstMatch(o.label) ?? RegExp(r'(\d+(\.\d+)?)').firstMatch(o.value);
      final v = m == null ? null : double.tryParse(m.group(1)!);
      if (v != null && v <= 100 && !out.contains(v)) out.add(v);
    }
    if (out.isEmpty) return [18, 16, 0];
    if (!out.contains(0)) out.add(0);
    return out;
  }
}
