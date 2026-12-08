// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:intl/intl.dart';

double toD(dynamic v, [double d = 0.0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.replaceAll(',', '')) ?? d;
  return d;
}

int toI(dynamic v, [int d = 0]) {
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? (double.tryParse(v)?.toInt() ?? d);
  return d;
}

String toS(dynamic v, [String d = '']) => v == null ? d : v.toString();

bool toB(dynamic v, [bool d = false]) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) return v == 'true' || v == '1';
  return d;
}

Map<String, dynamic> asMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<Map<String, dynamic>> asList(dynamic v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : <Map<String, dynamic>>[];

/// Extrae una lista de objetos de la respuesta: primero por [key],
/// si no existe usa la primera lista que encuentre.
List<Map<String, dynamic>> extractList(Map<String, dynamic> r, String key) {
  if (r[key] is List) return asList(r[key]);
  for (final e in r.entries) {
    if (e.key != 'ok' && e.value is List) return asList(e.value);
  }
  return <Map<String, dynamic>>[];
}

String money(num v, [String symbol = 'RD\$ ']) =>
    symbol + NumberFormat('#,##0.00', 'en_US').format(v);

String fmtDate(dynamic v) {
  final s = toS(v);
  if (s.isEmpty) return '';
  final d = DateTime.tryParse(s);
  if (d == null) return s;
  return DateFormat('dd/MM/yyyy HH:mm').format(d.toLocal());
}

String firstNonEmpty(List<dynamic> vals, [String d = '']) {
  for (final v in vals) {
    final s = toS(v);
    if (s.isNotEmpty) return s;
  }
  return d;
}
