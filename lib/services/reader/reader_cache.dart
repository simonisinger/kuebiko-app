import 'dart:convert';

import 'package:flutter/painting.dart';
import 'dart:ui' show Size;

import 'package:kuebiko_client/kuebiko_client.dart';

import '../../cache/storage.dart';
import '../client.dart';

class ReaderCacheService {
  static const readerCacheKey = 'pageConfigList';
  // bump whenever the pagination logic changes so old page mappings get recalculated
  static const layoutVersion = 3;

  /// Everything that decides how much fits on a page.
  Map<String, dynamic> _look(Size size, TextStyle style, TextScaler scaler) => {
    'layoutVersion': layoutVersion,
    'fontSize': style.fontSize,
    'fontFamily': settings.fontFamily,
    'lineHeight': style.height,
    'textScale': scaler.scale(100),
    'width': size.width,
    'height': size.height
  };

  Future<void> write(
      Book book,
      Size size,
      TextStyle style,
      TextScaler scaler,
      {required List<int> counts, required List<int> chapters}
  ) async {
    String configKey = _generateCacheConfigKey(book);
    await storage.write(
        key: configKey,
        value: jsonEncode({..._look(size, style, scaler), 'pageMapping': counts, 'chapterPages': chapters})
    );
    List pageConfigKeys = jsonDecode(await storage.read(key: readerCacheKey) ?? '[]');
    if (!pageConfigKeys.contains(configKey)) {
      pageConfigKeys.add(configKey);
      await storage.write(key: readerCacheKey, value: jsonEncode(pageConfigKeys));
    }
  }

  Future<void> clear() async {
    List renderCacheKeys = jsonDecode(await storage.read(key: readerCacheKey) ?? '[]');
    for (String key in renderCacheKeys) {
      await storage.delete(key: key);
    }
    await storage.write(key: readerCacheKey, value: '[]');
  }

  Future<void> remove(Book book) async {
    String configKey = _generateCacheConfigKey(book);
    await storage.delete(key: configKey);
    List pageConfigKeys = jsonDecode(await storage.read(key: readerCacheKey) ?? '[]');
    if (pageConfigKeys.remove(configKey)) {
      await storage.write(key: readerCacheKey, value: jsonEncode(pageConfigKeys));
    }
  }

  String _generateCacheConfigKey(Book book) => '${ClientService.service.getCurrentLocalName()}-${book.id}-pageconfig';

  Future<bool> has(Book book) async {
    List pageConfigKeys = jsonDecode(await storage.read(key: ReaderCacheService.readerCacheKey) ?? '[]');
    String configKey = _generateCacheConfigKey(book);
    return pageConfigKeys.contains(configKey);
  }

  /// The elements per page and the first pages of the chapters, if the book was laid out like this.
  Future<({List<int> counts, List<int> chapters})?> get(Book book, Size size, TextStyle style, TextScaler scaler) async {
    String? configRaw = await storage.read(key: _generateCacheConfigKey(book));
    if (configRaw == null) {
      return null;
    }
    Map config = jsonDecode(configRaw);
    if (_look(size, style, scaler).entries.any((entry) => config[entry.key] != entry.value)) {
      return null;
    }
    return (
      counts: (config['pageMapping'] as List).cast<int>(),
      chapters: (config['chapterPages'] as List).cast<int>()
    );
  }
}
