import 'package:flutter/material.dart';
import 'package:kuebiko_client/kuebiko_client.dart';

import '../book/book_image.dart';

/// shows the cover of the first volume of a series
class SeriesCover extends StatefulWidget {
  final Series series;

  const SeriesCover({super.key, required this.series});

  @override
  State<SeriesCover> createState() => _SeriesCoverState();
}

class _SeriesCoverState extends State<SeriesCover> {
  // keep the future so rebuilds don't trigger a new request
  late Future<Book?> _firstBook = _loadFirstBook();

  @override
  void didUpdateWidget(SeriesCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.series.id != widget.series.id) {
      _firstBook = _loadFirstBook();
    }
  }

  Future<Book?> _loadFirstBook() async {
    List<Book> books = await widget.series.books(BookSorting.name, SortingDirection.asc);
    return books.isEmpty ? null : books.first;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Book?>(
      future: _firstBook,
      builder: (BuildContext context, AsyncSnapshot<Book?> snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator(color: Theme.of(context).shadowColor)),
          );
        }
        Book? book = snapshot.data;
        if (book == null) {
          return Container(
            height: 120,
            decoration: BoxDecoration(
              color: Theme.of(context).shadowColor,
              borderRadius: const BorderRadius.all(Radius.circular(12))
            ),
          );
        }
        return BookImage(book: book);
      },
    );
  }
}
