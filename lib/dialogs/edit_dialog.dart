import 'package:flutter/material.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show BookType;

import '../data/app_state.dart';
import '../data/models.dart';
import '../generated/i18n/app_localizations.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import '../widget/feedback.dart';

String fieldLabel(AppLocalizations l, BookField field) => switch (field) {
  BookField.name => l.title,
  BookField.author => l.author,
  BookField.series => l.seriesSingle,
  BookField.number => l.volumeSingle,
  BookField.type => l.type,
  BookField.language => l.language,
  BookField.publisher => l.publisher,
  BookField.releaseDate => l.releaseDate,
  BookField.ageRating => l.ageRating,
  BookField.genre => l.genres,
  BookField.tag => l.tags,
  BookField.description => l.description,
};

String typeLabel(AppLocalizations l, BookType type) => switch (type) {
  BookType.lightNovel => l.typeLightNovel,
  BookType.manga => l.typeManga,
  BookType.comic => l.typeComic,
  BookType.other => l.typeOther,
};

/// The metadata of a book. The lock next to a field keeps the server from overwriting it when it
/// fetches the metadata again (`locked` of PUT /v1/update). Typing in a field locks it.
class EditDialog extends StatefulWidget {
  const EditDialog({super.key, required this.book});

  final Book book;

  @override
  State<EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<EditDialog> {
  final _form = GlobalKey<FormState>();
  late final Set<BookField> _locked = {...widget.book.locked};
  late final Map<BookField, TextEditingController> _text;
  late BookType? _type = widget.book.type;
  late int? _series = widget.book.seriesId;

  @override
  void initState() {
    super.initState();
    final book = widget.book;
    _text = {
      BookField.name: book.name,
      BookField.author: book.author,
      BookField.number: book.number?.toString() ?? '',
      BookField.language: book.language,
      BookField.publisher: book.publisher,
      BookField.releaseDate: book.released == null ? '' : _date(book.released!),
      BookField.ageRating: book.ageRating,
      BookField.genre: book.genres.join(', '),
      BookField.tag: book.tags.join(', '),
      BookField.description: book.description,
    }.map((field, value) => MapEntry(field, TextEditingController(text: value)));
  }

  @override
  void dispose() {
    for (final controller in _text.values) {
      controller.dispose();
    }
    super.dispose();
  }

  static String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static List<String> _list(String text) =>
      text.split(',').map((part) => part.trim()).where((part) => part.isNotEmpty).toList();

  void _lock(BookField field) {
    if (!_locked.contains(field)) setState(() => _locked.add(field));
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.read(context);
    String text(BookField field) => _text[field]!.text.trim();
    final saved = await attempt(
      context,
      () => state.saveMetadata(
        widget.book,
        name: text(BookField.name),
        author: text(BookField.author),
        seriesId: _series,
        number: num.tryParse(text(BookField.number).replaceAll(',', '.')),
        type: _type,
        language: text(BookField.language),
        publisher: text(BookField.publisher),
        released: DateTime.tryParse(text(BookField.releaseDate)),
        ageRating: text(BookField.ageRating),
        genres: _list(text(BookField.genre)),
        tags: _list(text(BookField.tag)),
        description: text(BookField.description),
        locked: _locked,
      ),
      done: context.l10n.saved,
    );
    if (saved && mounted) Navigator.pop(context);
  }

  Widget _lockButton(BookField field) {
    final locked = _locked.contains(field);
    final colors = KuebikoColors.of(context);
    return IconButton(
      tooltip: locked
          ? context.l10n.fieldLocked(fieldLabel(context.l10n, field))
          : context.l10n.fieldUnlocked(fieldLabel(context.l10n, field)),
      isSelected: locked,
      color: locked ? colors.accentText : colors.muted,
      icon: Icon(locked ? Icons.lock : Icons.lock_open),
      onPressed: () => setState(() => locked ? _locked.remove(field) : _locked.add(field)),
    );
  }

  /// A choice draws its icon itself, so the lock goes next to the arrow there.
  Widget _arrowAndLock(BookField field) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(
        Icons.arrow_drop_down,
      ), // in line with the locks of the text fields, which have no padding on this side
      Transform.translate(offset: const Offset(12, 0), child: _lockButton(field)),
    ],
  );

  /// The lock sits in the field, a locked field also has a coloured frame.
  InputDecoration _decoration(BookField field, {String? hint, bool choice = false}) {
    final frame = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: KuebikoColors.of(context).accentText, width: 1.5),
    );
    return InputDecoration(
      labelText: fieldLabel(context.l10n, field),
      hintText: hint,
      suffixIcon: choice ? null : _lockButton(field),
      enabledBorder: _locked.contains(field) ? frame : null,
    );
  }

  Widget _field(BookField field, {int lines = 1, String? hint, FormFieldValidator<String>? validator}) => TextFormField(
    controller: _text[field],
    minLines: lines,
    maxLines: lines == 1 ? 1 : lines + 4,
    validator: validator,
    onChanged: (_) => _lock(field),
    decoration: _decoration(field, hint: hint),
  );

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final l = context.l10n;
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 680;

    final series = DropdownButtonFormField<int?>(
      initialValue: _series,
      isExpanded: true,
      icon: _arrowAndLock(BookField.series),
      decoration: _decoration(BookField.series, choice: true),
      items: [
        if (widget.book.seriesId == null) DropdownMenuItem(child: Text(l.noSeries)),
        for (final s in state.seriesOf(widget.book.libraryId)) DropdownMenuItem(value: s.id, child: Text(s.name)),
      ],
      onChanged: (value) {
        _series = value;
        _lock(BookField.series);
      },
    );
    final type = DropdownButtonFormField<BookType>(
      initialValue: _type,
      isExpanded: true,
      icon: _arrowAndLock(BookField.type),
      decoration: _decoration(BookField.type, choice: true),
      items: [for (final t in BookType.values) DropdownMenuItem(value: t, child: Text(typeLabel(l, t)))],
      onChanged: (value) {
        _type = value;
        _lock(BookField.type);
      },
    );

    Widget pair(Widget a, Widget b) => wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: a),
              const SizedBox(width: 12),
              Expanded(child: b),
            ],
          )
        : Column(children: [a, const SizedBox(height: 14), b]);

    final fields = [
      _field(
        BookField.name,
        validator: (value) => value == null || value.trim().isEmpty ? l.fieldRequired : null,
      ),
      _field(BookField.author),
      pair(
        series,
        _field(
          BookField.number,
          validator: (value) => value!.trim().isEmpty || num.tryParse(value.trim().replaceAll(',', '.')) != null
              ? null
              : l.numberInvalid,
        ),
      ),
      pair(type, _field(BookField.language, hint: 'de')),
      pair(
        _field(BookField.publisher),
        _field(
          BookField.releaseDate,
          hint: l.dateHint,
          validator: (value) => value!.trim().isEmpty || DateTime.tryParse(value.trim()) != null
              ? null
              : l.dateInvalid,
        ),
      ),
      pair(_field(BookField.genre, hint: l.commaSeparated), _field(BookField.tag, hint: l.commaSeparated)),
      _field(BookField.ageRating),
      _field(BookField.description, lines: 3),
    ];

    return Dialog(
      insetPadding: wide ? const EdgeInsets.all(32) : EdgeInsets.zero,
      shape: wide ? null : const RoundedRectangleBorder(),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 780, maxHeight: wide ? size.height * .9 : double.infinity),
        child: SafeArea(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: wide ? MainAxisSize.min : MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 12, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.editMetadata, style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 4),
                            Text(
                              l.lockHint,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l.close,
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Flexible(
                  fit: wide ? FlexFit.loose : FlexFit.tight,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
                    child: Column(
                      children: [
                        for (final (i, field) in fields.indexed) ...[if (i > 0) const SizedBox(height: 14), field],
                      ],
                    ),
                  ),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
                      const SizedBox(width: 8),
                      BusyButton(onPressed: _save, label: l.save),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
