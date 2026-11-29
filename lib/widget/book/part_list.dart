import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../generated/i18n/app_localizations.dart';
import '../../pages/book/book_detail.dart';
import '../../services/ebook/book_part.dart';

/// lists the parts of a book, every part opens its own detail page to download and read it
class PartList extends StatefulWidget {
  final PartedBook book;

  const PartList({super.key, required this.book});

  @override
  State<PartList> createState() => _PartListState();
}

class _PartListState extends State<PartList> {
  late final Future<List<BookPart>> _parts = widget.book.parts();

  @override
  Widget build(BuildContext context) {
    AppLocalizations localizations = AppLocalizations.of(context)!;
    String locale = Localizations.localeOf(context).toString();
    return FutureBuilder<List<BookPart>>(
      future: _parts,
      builder: (BuildContext context, AsyncSnapshot<List<BookPart>> snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Text(snapshot.error.toString());
        }
        List<BookPart> parts = snapshot.data!;
        if (parts.isEmpty) {
          return Container();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(localizations.parts, style: Theme.of(context).textTheme.titleMedium),
            ),
            for (BookPart part in parts)
              ListTile(
                leading: Text(part.number.toString()),
                title: Text(part.name),
                subtitle: part.releaseDate == null
                    ? null
                    : Text(DateFormat.yMd(locale).format(part.releaseDate!)),
                onTap: () {
                  Navigator.of(context).pushNamed(BookDetailPage.route, arguments: part);
                },
              ),
          ],
        );
      },
    );
  }
}
