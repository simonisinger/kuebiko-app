import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import '../widget/feedback.dart';
import '../widget/form_parts.dart';

/// Creates a library or changes one. On a server it belongs to a folder, a local one just has a name.
class LibraryDialog extends StatefulWidget {
  const LibraryDialog({super.key, this.library});

  final Library? library;

  @override
  State<LibraryDialog> createState() => _LibraryDialogState();
}

class _LibraryDialogState extends State<LibraryDialog> {
  final _form = GlobalKey<FormState>();
  late String _name = widget.library?.name ?? '';
  late String? _path = widget.library?.path;
  String _newFolder = '';
  bool _adding = false;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.read(context);
    final library = widget.library;
    final saved = await attempt(
      context,
      () => library == null
          ? state.addLibrary(_name, state.server == null ? '/$_name' : _path!)
          : state.updateLibrary(library, _name, _path!),
      done: context.l10n.saved,
    );
    if (saved && mounted) Navigator.pop(context);
  }

  Future<void> _addFolder(VoidCallback reload) async {
    final state = AppScope.read(context);
    final name = _newFolder;
    if (name.isEmpty) return setState(() => _adding = false);
    if (!await attempt(context, () => state.createFolder(name)) || !mounted) return;
    setState(() {
      _path = name;
      _adding = false;
    });
    reload();
  }

  Widget _folders(BuildContext context, List<String> folders, VoidCallback reload) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final used = {
      for (final library in state.libraries)
        if (library != widget.library) library.path: library.name,
    };
    final names = {...folders, if (_path != null && _path!.isNotEmpty) _path!}.toList();

    return FormField<String>(
      validator: (_) => _path == null ? l.folderRequired : null,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.folderOnServer, style: text.titleSmall),
          const SizedBox(height: 8),
          if (names.isEmpty) Text(l.noFolders, style: text.bodySmall),
          if (names.isNotEmpty)
            Container(
              constraints: const BoxConstraints(maxHeight: 230),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: field.hasError ? scheme.error : KuebikoColors.of(context).hairline),
              ),
              child: Material(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(8),
                clipBehavior: Clip.antiAlias,
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final folder in names)
                      ListTile(
                        dense: true,
                        enabled: !used.containsKey(folder),
                        selected: folder == _path,
                        selectedTileColor: scheme.secondaryContainer,
                        selectedColor: scheme.onSecondaryContainer,
                        leading: Icon(folder == _path ? Icons.folder : Icons.folder_outlined),
                        title: Text(folder),
                        subtitle: used.containsKey(folder) ? Text(l.folderUsedBy(used[folder]!)) : null,
                        trailing: folder == _path ? const Icon(Icons.check) : null,
                        onTap: () => setState(() => _path = folder),
                      ),
                  ],
                ),
              ),
            ),
          if (field.hasError)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 12),
              child: Text(field.errorText!, style: text.bodySmall?.copyWith(color: scheme.error)),
            ),
          const SizedBox(height: 8),
          if (_adding)
            TextField(
              autofocus: true,
              onChanged: (v) => _newFolder = v.trim(),
              onSubmitted: (_) => _addFolder(reload),
              decoration: InputDecoration(
                labelText: l.newFolderName,
                suffixIcon: IconButton(
                  tooltip: l.createFolder,
                  icon: const Icon(Icons.check),
                  onPressed: () => _addFolder(reload),
                ),
              ),
            )
          else
            TextButton.icon(
              onPressed: () => setState(() => _adding = true),
              icon: const Icon(Icons.create_new_folder_outlined),
              label: Text(l.newFolder),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final l = context.l10n;
    return AlertDialog(
      title: Text(widget.library == null ? l.createLibrary : l.editNamed(widget.library!.name)),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 6),
          child: Form(
            key: _form,
            child: FieldColumn(
              children: [
                AppField(
                  label: l.libraryName,
                  initial: _name,
                  validator: Check(l).required,
                  onChanged: (v) => _name = v.trim(),
                ),
                if (state.server != null) Loaded(load: state.folders, builder: _folders),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        BusyButton(onPressed: _submit, label: widget.library == null ? l.create : l.save),
      ],
    );
  }
}
