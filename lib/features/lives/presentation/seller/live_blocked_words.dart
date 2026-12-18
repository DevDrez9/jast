import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api/lives_api.dart';
import '../../../../core/network/api_call.dart';

class LiveBlockedWords extends ConsumerStatefulWidget {
  const LiveBlockedWords({super.key});

  @override
  ConsumerState<LiveBlockedWords> createState() => _LiveBlockedWordsState();
}

class _LiveBlockedWordsState extends ConsumerState<LiveBlockedWords> {
  final _input = TextEditingController();
  List<String>? _words;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _update();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _update([List<String>? next]) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = ref.read(livesApiProvider);
      if (next == null) {
        final words = await api.blockedWords();
        if (mounted) _words = words;
      } else {
        await api.saveBlockedWords(next);
        if (!mounted) return;
        if (next.length > _words!.length) _input.clear();
        _words = next;
      }
    } catch (error) {
      if (error is AppException && error.statusCode == 404) {
        _words = null;
      } else {
        _error = apiErrorText(error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _add() {
    final word = _input.text.trim();
    final words = _words!;
    if (word.isEmpty || word.characters.length > 40 || words.length >= 100)
      return;
    if (words.any((w) => w.toLowerCase() == word.toLowerCase())) {
      setState(() => _error = 'Esa palabra ya está bloqueada.');
      return;
    }
    _update([...words, word]);
  }

  @override
  Widget build(BuildContext context) {
    final words = _words;
    if (words == null && _error == null) return const SizedBox.shrink();
    return ExpansionTile(
      title: const Text('Palabras bloqueadas del chat'),
      subtitle: words == null ? null : Text('${words.length}/100'),
      children: [
        if (_error != null) Text(_error!),
        if (words == null)
          TextButton(
            onPressed: () => _update(),
            child: const Text('Reintentar'),
          )
        else ...[
          Wrap(
            spacing: 6,
            children: [
              for (final word in words)
                InputChip(
                  label: Text(word, overflow: TextOverflow.ellipsis),
                  onDeleted: _busy
                      ? null
                      : () => _update([...words]..remove(word)),
                ),
            ],
          ),
          if (words.length < 100)
            TextField(
              controller: _input,
              enabled: !_busy,
              maxLength: 40,
              onSubmitted: (_) => _add(),
              decoration: InputDecoration(
                labelText: 'Palabra o frase',
                suffixIcon: IconButton(
                  tooltip: 'Agregar palabra',
                  onPressed: _busy ? null : _add,
                  icon: const Icon(Icons.add),
                ),
              ),
            ),
          if (_busy) const LinearProgressIndicator(),
        ],
      ],
    );
  }
}
