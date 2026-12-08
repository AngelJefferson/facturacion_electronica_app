// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'dart:async';
import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../network/api_exceptions.dart';
import '../utils/json_utils.dart';
import 'common.dart';

class PagedList extends StatefulWidget {
  final Future<Map<String, dynamic>> Function(int page, String q) fetch;
  final String listKey;
  final Widget Function(BuildContext, Map<String, dynamic>, Future<void> Function() reload) itemBuilder;
  final bool searchable;
  final String emptyText;
  final String searchHint;
  final Object? filterKey;

  const PagedList({
    super.key,
    required this.fetch,
    required this.listKey,
    required this.itemBuilder,
    this.searchable = true,
    this.emptyText = 'Sin resultados',
    this.searchHint = 'Buscar',
    this.filterKey,
  });

  @override
  State<PagedList> createState() => PagedListState();
}

class PagedListState extends State<PagedList> {
  final List<Map<String, dynamic>> _items = [];
  final ScrollController _sc = ScrollController();
  final TextEditingController _q = TextEditingController();
  int _page = 1;
  bool _loading = false;
  bool _more = true;
  String? _error;
  Timer? _deb;

  @override
  void initState() {
    super.initState();
    _sc.addListener(() {
      if (_sc.position.pixels >= _sc.position.maxScrollExtent - 200 && _more && !_loading) {
        _load();
      }
    });
    reload();
  }

  @override
  void didUpdateWidget(covariant PagedList old) {
    super.didUpdateWidget(old);
    if (old.filterKey != widget.filterKey) reload();
  }

  @override
  void dispose() {
    _deb?.cancel();
    _sc.dispose();
    _q.dispose();
    super.dispose();
  }

  Future<void> reload() async {
    _page = 1;
    _more = true;
    _items.clear();
    await _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await widget.fetch(_page, _q.text.trim());
      final l = extractList(r, widget.listKey);
      if (!mounted) return;
      setState(() {
        _items.addAll(l);
        final hasTotal = r['total'] != null;
        _more = l.isNotEmpty &&
            (hasTotal ? _items.length < toI(r['total']) : l.length >= AppConfig.perPage);
        _page++;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Error inesperado: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_items.isEmpty && _loading) {
      body = const Loading();
    } else if (_items.isEmpty && _error != null) {
      body = ErrorState(_error!, onRetry: reload);
    } else if (_items.isEmpty) {
      body = RefreshIndicator(
        onRefresh: reload,
        child: ListView(children: [SizedBox(height: 300, child: EmptyState(widget.emptyText))]),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: reload,
        child: ListView.builder(
          controller: _sc,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 88),
          itemCount: _items.length + (_loading || _error != null ? 1 : 0),
          itemBuilder: (c, i) {
            if (i >= _items.length) {
              return _error != null
                  ? ErrorState(_error!, onRetry: _load)
                  : const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator()));
            }
            return widget.itemBuilder(c, _items[i], reload);
          },
        ),
      );
    }
    return Column(children: [
      if (widget.searchable)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            controller: _q,
            decoration: InputDecoration(
              hintText: widget.searchHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _q.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _q.clear();
                        reload();
                      }),
            ),
            onChanged: (_) {
              _deb?.cancel();
              _deb = Timer(const Duration(milliseconds: 500), reload);
            },
          ),
        ),
      Expanded(child: body),
    ]);
  }
}
