import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:vyonixmusic/presentation/widgets/glass_container.dart';

class GlassSearchBar extends StatefulWidget {
  const GlassSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    this.hintText = 'Buscar canciones, albumes, artistas...',
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String hintText;

  @override
  State<GlassSearchBar> createState() => _GlassSearchBarState();
}

class _GlassSearchBarState extends State<GlassSearchBar> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechAvailable = false;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _speech.cancel();
    super.dispose();
  }

  void _onTextChanged() => setState(() {});

  Future<void> _initSpeech() async {
    try {
      _speechAvailable = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          setState(() => _listening = _speech.isListening);
        },
        onError: (_) {
          if (!mounted) return;
          setState(() => _listening = false);
        },
      );
      if (mounted) setState(() {});
    } catch (_) {
      _speechAvailable = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _toggleVoiceSearch() async {
    final permission = await Permission.microphone.request();
    if (!permission.isGranted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Necesitamos permiso de micrófono para buscar por voz.'),
        ),
      );
      return;
    }

    if (!_speechAvailable) {
      await _initSpeech();
    }

    if (!_speechAvailable) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El reconocimiento de voz no está disponible en este dispositivo.'),
        ),
      );
      return;
    }

    if (_speech.isListening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }

    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(
        localeId: 'es_ES',
        listenMode: stt.ListenMode.search,
        partialResults: true,
      ),
      onResult: (result) {
        final recognized = result.recognizedWords.trim();
        if (recognized.isNotEmpty) {
          widget.controller.text = recognized;
          widget.controller.selection = TextSelection.collapsed(
            offset: recognized.length,
          );
          widget.onChanged(recognized);
        }
      },
    );

    if (mounted) {
      setState(() => _listening = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GlassContainer(
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: Colors.white.withValues(alpha: 0.45)),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: widget.controller,
              onChanged: widget.onChanged,
              style: Theme.of(context).textTheme.bodyLarge,
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: Theme.of(context).textTheme.bodyMedium,
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          if (widget.controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 20),
              color: scheme.secondary,
              onPressed: () {
                widget.controller.clear();
                widget.onChanged('');
              },
            ),
          IconButton(
            tooltip: _listening ? 'Detener micrófono' : 'Buscar con voz',
            icon: Icon(
              _listening ? Icons.mic_rounded : Icons.mic_none_rounded,
              size: 20,
            ),
            color: _listening
                ? scheme.secondary
                : Colors.white.withValues(alpha: 0.7),
            onPressed: _toggleVoiceSearch,
          ),
        ],
      ),
    );
  }
}
