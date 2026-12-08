// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/core.dart';

class VideosTab extends StatefulWidget {
  const VideosTab({super.key});
  @override
  State<VideosTab> createState() => _VideosTabState();
}

class _VideosTabState extends State<VideosTab> {
  List<Map<String, dynamic>> _v = [];
  bool _loading = true;
  String? _error;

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
      final r = await ApiClient.i.get('/videos');
      if (mounted) setState(() => _v = extractList(r, 'videos'));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _play(Map<String, dynamic> v) async {
    var url = toS(v['url']);
    if (url.isEmpty && toS(v['codigo_youtube']).isNotEmpty) url = 'https://www.youtube.com/watch?v=${v['codigo_youtube']}';
    if (url.isEmpty) return;
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) showSnack(context, 'No se pudo abrir el video.');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Loading();
    if (_error != null) return ErrorState(_error!, onRetry: _load);
    if (_v.isEmpty) return const EmptyState('No hay videos.');
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        itemCount: _v.length,
        itemBuilder: (c, i) {
          final v = _v[i];
          return Card(
            margin: const EdgeInsets.all(8),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _play(v),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Stack(alignment: Alignment.center, children: [
                  NetImage(toS(v['miniatura']), height: 190, width: double.infinity),
                  const Icon(Icons.play_circle_fill, size: 64, color: Colors.white70),
                ]),
                Padding(padding: const EdgeInsets.all(12), child: Text(toS(v['nombre']), style: Theme.of(context).textTheme.titleMedium)),
              ]),
            ),
          );
        },
      ),
    );
  }
}
