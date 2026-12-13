import 'dart:convert';

import 'package:kuebiko_client/kuebiko_client.dart';

import '../../cache/storage.dart';
import '../client.dart';

/// The reading position of the books.
///
/// The reader counts content elements, a server counts pages: what it counted itself or what was
/// sent as `max_page` with the upload. So a position is converted in both directions. This device
/// also keeps the exact one, for books without a server and to come back to the same page.
class ReadingProgressService {
  static const String unsynchedKey = 'progress.unsynched';

  static String localKey(Book book) => 'progress.${ClientService.service.getCurrentLocalName()}.${book.id}';

  /// [position] of [total] elements as page of [maxPage]. Only the end counts as finished.
  static int toServerPage(int position, int total, int maxPage) {
    if (maxPage <= 0 || total <= 0) {
      return position;
    }
    if (position >= total) {
      return maxPage;
    }
    if (position <= 0 || maxPage == 1) {
      return 0;
    }
    return (position * maxPage / total).round().clamp(1, maxPage - 1);
  }

  static int fromServerPage(int page, int total, int maxPage) {
    if (maxPage <= 0) {
      return page.clamp(0, total);
    }
    return page >= maxPage ? total : (page * total / maxPage).round().clamp(0, total);
  }

  bool get _isServer => ClientService.service.selectedClient is KuebikoClient;

  Future<Progress?> local(Book book) async {
    final String? raw = await storage.read(key: localKey(book));
    if (raw == null) {
      return null;
    }
    final Map data = jsonDecode(raw);
    return Progress(currentPage: data['currentPage'], maxPage: data['maxPage']);
  }

  Future<void> remove(Book book) => storage.delete(key: localKey(book));

  /// Where to open a book of [total] elements.
  Future<int> load(Book book, int total) async {
    final Progress? local = await this.local(book);
    final int localPosition = local == null || local.maxPage <= 0
        ? 0
        : (local.maxPage == total ? local.currentPage : (local.currentPage * total / local.maxPage).round()).clamp(0, total);
    if (!_isServer) {
      return localPosition;
    }
    try {
      final Progress server = await book.getProgress();
      // the same page: the exact position of this device is better
      if (local != null && toServerPage(localPosition, total, server.maxPage) == server.currentPage) {
        return localPosition;
      }
      return fromServerPage(server.currentPage, total, server.maxPage);
    } catch (_) {
      return localPosition;
    }
  }

  /// Returns what the server now has, or the local position for books without a server.
  Future<Progress> save(Book book, int position, int total, {int serverMaxPage = 0}) async {
    await storage.write(key: localKey(book), value: jsonEncode({'currentPage': position, 'maxPage': total}));
    if (!_isServer) {
      return Progress(currentPage: position, maxPage: total);
    }
    final Progress progress = Progress(
        currentPage: toServerPage(position, total, serverMaxPage),
        maxPage: serverMaxPage > 0 ? serverMaxPage : total
    );
    try {
      await book.setProgress(progress);
      await _forget(book);
    } catch (_) {
      await _remember(book, progress);
    }
    return progress;
  }

  Future<List<Map>> _unsynched() async =>
      (jsonDecode(await storage.read(key: unsynchedKey) ?? '[]') as List)
          // entries of older versions do not say which book they belong to
          .whereType<Map>().where((entry) => entry['client'] != null && entry['book'] != null).toList();

  bool _isFor(Map entry, Book book) =>
      entry['client'] == ClientService.service.getCurrentLocalName() && entry['book'] == book.id;

  Future<void> _remember(Book book, Progress progress) async {
    final List<Map> entries = (await _unsynched())..removeWhere((entry) => _isFor(entry, book));
    entries.add({
      'client': ClientService.service.getCurrentLocalName(),
      'book': book.id,
      'currentPage': progress.currentPage,
      'maxPage': progress.maxPage
    });
    await storage.write(key: unsynchedKey, value: jsonEncode(entries));
  }

  Future<void> _forget(Book book) async {
    final List<Map> entries = await _unsynched();
    final int count = entries.length;
    entries.removeWhere((entry) => _isFor(entry, book));
    if (entries.length != count) {
      await storage.write(key: unsynchedKey, value: jsonEncode(entries));
    }
  }

  /// Sends what was read without a connection. [find] returns the book with an id of this client.
  Future<void> synchronize(Book? Function(int id) find) async {
    if (!_isServer) {
      return;
    }
    for (final Map entry in await _unsynched()) {
      final Book? book = find(entry['book']);
      if (book == null || !_isFor(entry, book)) {
        continue;
      }
      try {
        await book.setProgress(Progress(currentPage: entry['currentPage'], maxPage: entry['maxPage']));
        await _forget(book);
      } catch (_) {
        return; // still offline
      }
    }
  }
}
