// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import '../../core/core.dart';

class ForumTab extends StatefulWidget {
  const ForumTab({super.key});
  @override
  State<ForumTab> createState() => _ForumTabState();
}

class _ForumTabState extends State<ForumTab> {
  final GlobalKey<PagedListState> _key = GlobalKey<PagedListState>();
  String _alcance = 'todos';

  Future<void> _create() async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const NewQuestionScreen()));
    if (ok == true) _key.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(onPressed: _create, child: const Icon(Icons.edit)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'todos', label: Text('Todos')), ButtonSegment(value: 'matricula', label: Text('Mi matrícula'))],
            selected: {_alcance},
            onSelectionChanged: (s) => setState(() => _alcance = s.first),
          ),
        ),
        Expanded(
          child: PagedList(
            key: _key,
            listKey: 'preguntas',
            filterKey: _alcance,
            searchHint: 'Buscar en el foro',
            emptyText: 'Aún no hay preguntas.',
            fetch: (p, q) => ApiClient.i.get('/foro/preguntas', query: {'pagina': p, 'alcance': _alcance, if (q.isNotEmpty) 'buscar': q}),
            itemBuilder: (ctx, q, reload) => ListTile(
              leading: const Icon(Icons.help_outline),
              title: Text(toS(q['titulo'])),
              subtitle: Text('${firstNonEmpty([q['autor'], q['nombre']], 'Anónimo')} · ${fmtDate(q['creado'])}'),
              trailing: q['respuestas'] == null ? null : Text(q['respuestas'] is List ? '${(q['respuestas'] as List).length}' : toS(q['respuestas'])),
              onTap: () async {
                await Navigator.push(ctx, MaterialPageRoute(builder: (_) => QuestionScreen(id: toI(q['id']))));
                reload();
              },
            ),
          ),
        ),
      ]),
    );
  }
}

class NewQuestionScreen extends StatefulWidget {
  const NewQuestionScreen({super.key});
  @override
  State<NewQuestionScreen> createState() => _NewQuestionScreenState();
}

class _NewQuestionScreenState extends State<NewQuestionScreen> {
  final _form = GlobalKey<FormState>();
  final _t = TextEditingController();
  final _c = TextEditingController();
  bool _busy = false;

  Future<void> _send() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      await ApiClient.i.post('/foro/preguntas', data: {'titulo': _t.text.trim(), 'contenido': _c.text.trim()});
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva pregunta')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child: Column(children: [
            AppField(_t, 'Título', required: true),
            AppField(_c, 'Contenido', required: true, lines: 6),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : _send, child: _busy ? const CircularProgressIndicator() : const Text('Publicar'))),
          ]),
        ),
      ),
    );
  }
}

class QuestionScreen extends StatefulWidget {
  final int id;
  const QuestionScreen({super.key, required this.id});
  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  Map<String, dynamic>? _q;
  String? _error;
  final _reply = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final r = await ApiClient.i.get('/foro/preguntas/${widget.id}');
      if (mounted) setState(() => _q = asMap(r['pregunta']).isNotEmpty ? asMap(r['pregunta']) : r);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _send() async {
    final t = _reply.text.trim();
    if (t.isEmpty) return;
    setState(() => _busy = true);
    try {
      await ApiClient.i.post('/foro/preguntas/${widget.id}/respuestas', data: {'contenido': t});
      _reply.clear();
      await _load();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _q;
    final resp = q == null ? <Map<String, dynamic>>[] : asList(q['respuestas']);
    return Scaffold(
      appBar: AppBar(title: const Text('Pregunta')),
      body: _error != null
          ? ErrorState(_error!, onRetry: _load)
          : q == null
              ? const Loading()
              : Column(children: [
                  Expanded(
                    child: ListView(padding: const EdgeInsets.all(16), children: [
                      Text(toS(q['titulo']), style: Theme.of(context).textTheme.titleLarge),
                      Text('${firstNonEmpty([q['autor'], q['nombre']], 'Anónimo')} · ${fmtDate(q['creado'])}', style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 8),
                      Text(toS(q['contenido'])),
                      const Divider(height: 32),
                      Text('Respuestas (${resp.length})', style: Theme.of(context).textTheme.titleMedium),
                      if (resp.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('Sé el primero en responder.')),
                      for (final r in resp)
                        Card(child: ListTile(title: Text(toS(r['contenido'])), subtitle: Text('${firstNonEmpty([r['autor'], r['nombre']], 'Anónimo')} · ${fmtDate(r['creado'])}'))),
                    ]),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Row(children: [
                        Expanded(child: TextField(controller: _reply, decoration: const InputDecoration(hintText: 'Escribe una respuesta'))),
                        IconButton.filled(onPressed: _busy ? null : _send, icon: const Icon(Icons.send)),
                      ]),
                    ),
                  ),
                ]),
    );
  }
}
