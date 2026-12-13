import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import '../widget/feedback.dart';

/// Upload behind the "+" at the top, into the library that is open.
class UploadDialog extends StatefulWidget {
  const UploadDialog({super.key, required this.library});

  final Library library;

  @override
  State<UploadDialog> createState() => _UploadDialogState();
}

class _UploadDialogState extends State<UploadDialog> {
  final List<PlatformFile> _files = [];

  Future<void> _pick() => attempt(context, () async {
    final state = AppScope.read(context);
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      // this device only reads epub, a server converts the others
      allowedExtensions: ['epub', if (state.server != null) ...['pdf', 'cbz']],
    );
    if (mounted) setState(() => _files.addAll(picked));
  });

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

    return AlertDialog(
      title: Text(l.uploadTo(widget.library.name)),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: _pick,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: scheme.outline, width: 1.5),
                    color: scheme.surfaceContainerHigh,
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.upload_file_outlined, size: 34, color: colors.accentText),
                      const SizedBox(height: 10),
                      Text(l.selectFiles, style: text.titleSmall),
                      const SizedBox(height: 2),
                      Text(server ? l.uploadFormats : 'EPUB', style: text.bodySmall),
                    ],
                  ),
                ),
              ),
              for (final file in _files)
                ListTile(
                  contentPadding: const EdgeInsets.only(left: 4),
                  leading: const Icon(Icons.description_outlined),
                  title: Text(file.name),
                  trailing: IconButton(
                    tooltip: l.removeNamed(file.name),
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _files.remove(file)),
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
