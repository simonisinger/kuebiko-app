import 'package:kuebiko_client/kuebiko_client.dart' show BookType;

import '../../enum/read_direction.dart';
import '../../enum/page_side.dart';
import '../../pages/reader/content/content_element.dart';

abstract class Reader {
  Future<void> convert();

  Future<Map<String, Map<String, List<ContentElement>>>> convertToObjects();

  ReadDirection get readDirection;

  BookType get bookType;

  /// Where the book wants its pages to lie, by the file names of [convertToObjects].
  Map<String, PageSide> get pageSides;
}