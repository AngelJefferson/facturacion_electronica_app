// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/core.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _d;
  String? _error;
  bool _loading = true;
  DateTimeRange? _range;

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
      final f = DateFormat('yyyy-MM-dd');
      final r = await ApiClient.i.get('/estadisticas', query: {
        if (_range != null) 'desde': f.format(_range!.start),
        if (_range != null) 'hasta': f.format(_range!.end),
      });
      if (mounted) setState(() => _d = r);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
        context: context, firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 1)));
    if (r != null) {
      _range = r;
      _load();
    }
  }

  Widget _kpi(String t, String v, IconData i) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Icon(i, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t, style: Theme.of(context).textTheme.labelMedium),
                FittedBox(child: Text(v, style: Theme.of(context).textTheme.titleMedium)),
              ]),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inicio'), actions: [
        IconButton(icon: const Icon(Icons.date_range), onPressed: _pickRange),
        if (_range != null)
          IconButton(
              icon: const Icon(Icons.filter_alt_off),
              onPressed: () {
                _range = null;
                _load();
              }),
      ]),
      body: _loading
          ? const Loading()
          : _error != null
              ? ErrorState(_error!, onRetry: _load)
              : RefreshIndicator(onRefresh: _load, child: _content()),
    );
  }

  Widget _content() {
    final d = _d ?? {};
    final r = asMap(d['resumen']);
    final w = (MediaQuery.of(context).size.width - 40) / 2;
    final kpis = [
      _kpi('Facturas', toI(r['facturas']).toString(), Icons.receipt_long),
      _kpi('Total facturado', money(toD(r['total'])), Icons.attach_money),
      _kpi('ITBIS', money(toD(r['itbis'])), Icons.percent),
      _kpi('Promedio', money(toD(r['promedio'])), Icons.analytics_outlined),
      _kpi('Factura mayor', money(toD(r['factura_mayor'])), Icons.trending_up),
      _kpi('Clientes', toI(r['clientes']).toString(), Icons.people_outline),
      _kpi('Productos', toI(r['productos']).toString(), Icons.inventory_2_outlined),
      _kpi('Borradores', toI(r['borradores']).toString(), Icons.drafts_outlined),
    ];
    final estados = asMap(d['por_estado']);
    final colors = {
      'enviado': Colors.blue,
      'aceptado': Colors.green,
      'aceptado_obs': Colors.orange,
      'rechazado': Colors.red,
    };
    final sections = <PieChartSectionData>[];
    estados.forEach((k, v) {
      final n = toD(v);
      if (n > 0) {
        sections.add(PieChartSectionData(
            value: n, title: n.toInt().toString(), color: colors[k] ?? Colors.grey, radius: 55,
            titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)));
      }
    });
    final meses = asList(d['por_mes']);
    final mm = meses.length > 12 ? meses.sublist(meses.length - 12) : meses;
    final dias = asList(d['por_dia']);
    final dd = dias.length > 30 ? dias.sublist(dias.length - 30) : dias;
    final noTitles = const AxisTitles(sideTitles: SideTitles(showTitles: false));

    return ListView(padding: const EdgeInsets.all(12), children: [
      Wrap(spacing: 8, runSpacing: 0, children: kpis.map((k) => SizedBox(width: w, child: k)).toList()),
      const SizedBox(height: 12),
      Text('Facturas por estado', style: Theme.of(context).textTheme.titleMedium),
      SizedBox(
        height: 190,
        child: sections.isEmpty
            ? const EmptyState('Sin datos')
            : PieChart(PieChartData(sections: sections, centerSpaceRadius: 30)),
      ),
      Wrap(spacing: 12, children: estados.keys.map((k) {
        return Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.circle, size: 10, color: colors[k] ?? Colors.grey),
          const SizedBox(width: 4),
          Text('$k: ${toI(estados[k])}', style: const TextStyle(fontSize: 12)),
        ]);
      }).toList()),
      const SizedBox(height: 16),
      Text('Total por mes', style: Theme.of(context).textTheme.titleMedium),
      SizedBox(
        height: 220,
        child: mm.isEmpty
            ? const EmptyState('Sin datos')
            : BarChart(BarChartData(
                barGroups: [
                  for (var i = 0; i < mm.length; i++)
                    BarChartGroupData(x: i, barRods: [BarChartRodData(toY: toD(mm[i]['total']), width: 14)])
                ],
                titlesData: FlTitlesData(
                  topTitles: noTitles,
                  rightTitles: noTitles,
                  leftTitles: noTitles,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, m) {
                        final i = v.toInt();
                        if (i < 0 || i >= mm.length) return const SizedBox();
                        final p = toS(mm[i]['periodo']);
                        return Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(p.length > 7 ? p.substring(p.length - 7) : p, style: const TextStyle(fontSize: 9)));
                      },
                    ),
                  ),
                ),
              )),
      ),
      const SizedBox(height: 16),
      Text('Facturación diaria', style: Theme.of(context).textTheme.titleMedium),
      SizedBox(
        height: 200,
        child: dd.isEmpty
            ? const EmptyState('Sin datos')
            : LineChart(LineChartData(
                lineBarsData: [
                  LineChartBarData(
                    isCurved: true,
                    spots: [for (var i = 0; i < dd.length; i++) FlSpot(i.toDouble(), toD(dd[i]['total']))],
                  )
                ],
                titlesData: FlTitlesData(topTitles: noTitles, rightTitles: noTitles, bottomTitles: noTitles),
              )),
      ),
      const SizedBox(height: 16),
      Text('Por tipo de e-CF', style: Theme.of(context).textTheme.titleMedium),
      ...asList(d['por_tipo']).map((t) => ListTile(
            dense: true,
            title: Text('${toS(t['tipo_ecf'])} · ${toS(t['nombre'])}'),
            subtitle: Text('${toI(t['cantidad'])} facturas · ITBIS ${money(toD(t['itbis']))}'),
            trailing: Text(money(toD(t['total']))),
          )),
    ]);
  }
}
