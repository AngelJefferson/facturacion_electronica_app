// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import '../../core/core.dart';

class NewsTab extends StatelessWidget {
  const NewsTab({super.key});
  @override
  Widget build(BuildContext context) {
    return PagedList(
      listKey: 'noticias',
      searchable: false,
      emptyText: 'No hay noticias.',
      fetch: (p, q) => ApiClient.i.get('/noticias', query: {'pagina': p, 'por_pagina': AppConfig.perPage}),
      itemBuilder: (ctx, n, reload) => ListTile(
        leading: const Icon(Icons.article_outlined),
        title: Text(firstNonEmpty([n['titulo'], n['nombre']], 'Noticia')),
        subtitle: Text(firstNonEmpty([n['resumen'], n['extracto'], fmtDate(n['fecha'])]), maxLines: 2, overflow: TextOverflow.ellipsis),
        onTap: () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => NewsDetailScreen(id: toI(n['id'])))),
      ),
    );
  }
}

class NewsDetailScreen extends StatefulWidget {
  final int id;
  const NewsDetailScreen({super.key, required this.id});
  @override
  State<NewsDetailScreen> createState() => _NewsDetailScreenState();
}

class _NewsDetailScreenState extends State<NewsDetailScreen> {
  Map<String, dynamic>? _n;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final r = await ApiClient.i.get('/noticias/${widget.id}');
      if (mounted) setState(() => _n = asMap(r['noticia']).isNotEmpty ? asMap(r['noticia']) : r);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _n;
    return Scaffold(
      appBar: AppBar(title: const Text('Noticia')),
      body: _error != null
          ? ErrorState(_error!, onRetry: _load)
          : n == null
              ? const Loading()
              : ListView(padding: const EdgeInsets.all(16), children: [
                  if (toS(firstNonEmpty([n['imagen_url'], n['imagen']])).isNotEmpty)
                    NetImage(firstNonEmpty([n['imagen_url'], n['imagen']]), height: 180, width: double.infinity),
                  const SizedBox(height: 12),
                  Text(firstNonEmpty([n['titulo'], n['nombre']]), style: Theme.of(context).textTheme.headlineSmall),
                  Text(fmtDate(n['fecha'] ?? n['creado']), style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 12),
                  SelectableText(firstNonEmpty([n['contenido'], n['cuerpo'], n['texto'], n['resumen']])),
                ]),
    );
  }
}
