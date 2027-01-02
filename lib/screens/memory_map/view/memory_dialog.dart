import 'package:flutter/material.dart';
import '../viewmodel/memory_controller.dart';
import '../viewmodel/voice_note.dart';

class MemoryDialog extends StatefulWidget {
  const MemoryDialog({super.key, required this.title, this.note, this.save});
  final String title;
  final Memory? note;
  final Future<void> Function(Memory)? save;
  @override
  State<MemoryDialog> createState() => _MemoryDialogState();
}

class _MemoryDialogState extends State<MemoryDialog> {
  late final voice = VoiceNote(widget.note?.voice);
  String text = '';
  String? error;
  bool busy = false, saved = false;
  bool addVoice = false;
  void refresh() {
    if (mounted) setState(() {});
  }

  void failed() {
    if (mounted) setState(() => error = 'Could not play this recording.');
  }

  @override
  void initState() {
    super.initState();
    addVoice = widget.note?.voice != null;
    if (widget.note != null) {
      text = widget.note!.voice != null ? widget.note!.label : widget.note!.text;
    }
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (_) {
      error =
          'Could not complete this action. Check microphone access and storage.';
    } finally {
      busy = false;
      refresh();
    }
  }

  @override
  void dispose() {
    voice.close(keep: saved || widget.note != null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.note == null;
    final hasVoice = voice.fileName != null;
    final valid = text.isNotEmpty && (!addVoice || hasVoice);
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(widget.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (editing) ...[
              TextField(
                autofocus: true,
                maxLength: 48,
                decoration: InputDecoration(
                  labelText: addVoice
                      ? 'Voice memory label (required)'
                      : 'Memory text (required)',
                  hintText: addVoice
                      ? 'Name this voice memory'
                      : 'Write a memory',
                ),
                onChanged: (v) => setState(() => text = v.trim()),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: addVoice,
                title: const Text('Add voice recording'),
                subtitle: const Text('Optional'),
                secondary: const Icon(Icons.mic_none_rounded),
                onChanged: busy
                    ? null
                    : (value) async {
                        final enabled = value == true;
                        setState(() => addVoice = enabled);
                        if (!enabled && voice.fileName != null) {
                          await voice.discard();
                          refresh();
                        }
                      },
              ),
            ] else if (widget.note!.voice != null || widget.note!.text.isNotEmpty)
              Text(widget.note!.voice != null ? widget.note!.label : widget.note!.text),
            const SizedBox(height: 12),
            if (addVoice && voice.recording)
              FilledButton.icon(
                onPressed: busy ? null : () => run(voice.stop),
                icon: const Icon(Icons.stop),
                label: const Text('Stop recording'),
              )
            else if (addVoice && hasVoice)
              Wrap(
                children: [
                  TextButton.icon(
                    onPressed: busy
                        ? null
                        : () => run(() => voice.toggle(refresh, failed)),
                    icon: Icon(voice.playing ? Icons.pause : Icons.play_arrow),
                    label: Text(voice.playing ? 'Pause' : 'Play'),
                  ),
                  if (editing) ...[
                    TextButton.icon(
                      onPressed: busy ? null : () => run(voice.start),
                      icon: const Icon(Icons.replay),
                      label: const Text('Retry'),
                    ),
                    IconButton(
                      tooltip: 'Remove voice',
                      onPressed: busy ? null : () => run(voice.discard),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ],
              )
            else if (editing && addVoice)
              OutlinedButton.icon(
                onPressed: busy ? null : () => run(voice.start),
                icon: const Icon(Icons.mic),
                label: const Text('Record voice'),
              ),
            if (busy) const LinearProgressIndicator(),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: Text(editing ? 'Cancel' : 'Close'),
          ),
          if (editing)
            FilledButton(
              onPressed: busy || voice.recording || !valid
                  ? null
                  : () => run(() async {
                      final note = (
                        label: text,
                        text: addVoice ? '' : text,
                        voice: voice.fileName,
                      );
                      await widget.save!(note);
                      saved = true;
                      if (context.mounted) Navigator.pop(context, note);
                    }),
              child: const Text('Save'),
            ),
        ],
      ),
    );
  }
}
