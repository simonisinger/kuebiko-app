import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../services/storage/dropped_file.dart';
import '../theme/kuebiko_theme.dart';
import '../widget/feedback.dart';

/// A browser holds a whole file in memory while it uploads it, so a file this big can stall or
/// crash the tab.
const largeUploadBytes = 500 * 1024 * 1024;

String _fileSize(int bytes) => bytes >= 1024 * 1024 * 1024
    ? '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB'
    : '${(bytes / (1024 * 1024)).ceil()} MB';

/// Upload behind the "+" at the top, into the library that is open.
class UploadDialog extends StatefulWidget {
  const UploadDialog({super.key, required this.library, this.inBrowser = kIsWeb});

  final Library library;

  /// Only a browser has to read a file as a whole, so only there large files get a warning.
  final bool inBrowser;

  @override
  State<UploadDialog> createState() => _UploadDialogState();
}

class _UploadDialogState extends State<UploadDialog> {
  final List<PlatformFile> _files = [];
  final Map<PlatformFile, int> _sizes = {};

  bool _dragging = false;

  // this device only reads epub, a server converts the others
  List<String> get _formats => ['epub', if (AppScope.read(context).server != null) ...['pdf', 'cbz']];

  Future<void> _pick() => attempt(context, () async {
    final picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: _formats);
    await _add(picked);
  });

  /// Files dragged onto the dialog (#38); other formats are left out like in the picker.
  Future<void> _drop(DropDoneDetails details) => attempt(context, () async {
    setState(() => _dragging = false);
    final formats = _formats;
    await _add([
      for (final file in details.files)
        if (formats.contains(file.name.split('.').last.toLowerCase())) DroppedFile(file),
    ]);
  });

  Future<void> _add(List<PlatformFile> picked) async {
    final sizes = <PlatformFile, int>{};
    for (final file in picked) {
      final size = await file.length();
      if (size != null) sizes[file] = size;
    }
    if (mounted) {
      setState(() {
        _files.addAll(picked);
        _sizes.addAll(sizes);
      });
    }
  }

  void _upload() {
    AppScope.read(context).upload(_files, widget.library);
    say(context, context.l10n.uploadStarted(_files.length, widget.library.name), tasks: true);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = KuebikoColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final server = AppScope.read(context).server != null;
    final large = [
      if (widget.inBrowser)
        for (final file in _files)
          if ((_sizes[file] ?? 0) >= largeUploadBytes) _sizes[file]!,
    ];

    return AlertDialog(
      title: Text(l.uploadTo(widget.library.name)),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropTarget(
                onDragEntered: (_) => setState(() => _dragging = true),
                onDragExited: (_) => setState(() => _dragging = false),
                onDragDone: _drop,
                child: InkWell(
                onTap: _pick,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _dragging ? colors.accentText : scheme.outline, width: _dragging ? 2.5 : 1.5),
                    color: scheme.surfaceContainerHigh,
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.upload_file_outlined, size: 34, color: colors.accentText),
                      const SizedBox(height: 10),
                      Text(l.selectFiles, style: text.titleSmall),
                      Text(l.orDropFiles, style: text.bodySmall),
                      const SizedBox(height: 2),
                      Text(server ? l.uploadFormats : 'EPUB', style: text.bodySmall),
                    ],
                  ),
                ),
              ),
              ),
              for (final file in _files)
                ListTile(
                  contentPadding: const EdgeInsets.only(left: 4),
                  leading: widget.inBrowser && (_sizes[file] ?? 0) >= largeUploadBytes
                      ? Icon(Icons.warning_amber_outlined, color: scheme.error)
                      : const Icon(Icons.description_outlined),
                  title: Text(file.name),
                  subtitle: _sizes[file] == null ? null : Text(_fileSize(_sizes[file]!)),
                  trailing: IconButton(
                    tooltip: l.removeNamed(file.name),
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _files.remove(file)),
                  ),
                ),
              if (large.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    l.uploadLarge(
                      large.length,
                      _fileSize(large.reduce((a, b) => a > b ? a : b)),
                    ),
                    style: text.bodySmall?.copyWith(color: scheme.error),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(onPressed: _files.isEmpty ? null : _upload, child: Text(l.upload)),
      ],
    );
  }
}
