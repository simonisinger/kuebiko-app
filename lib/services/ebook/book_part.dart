import 'package:kuebiko_client/kuebiko_client.dart';

/// A part of a book which is published and read on its own,
/// e.g. the parts of a j-novel club volume or the chapters of a web novel.
/// A part is a book itself, so it can be downloaded, read and tracked like any other book.
/// The id of a part must not collide with the ids of the books of the same client.
abstract interface class BookPart implements Book {
  /// position of the part inside its book, starting at 1
  int get number;

  /// null if the provider doesn't publish a release date
  DateTime? get releaseDate;
}

/// Books which are split up in parts that can be read separately.
abstract interface class PartedBook implements Book {
  /// the parts in reading order
  Future<List<BookPart>> parts();
}
