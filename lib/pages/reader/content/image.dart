import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as image;

import 'content_element.dart';

class ImageContent extends ContentElement {
  final Future<List<int>> Function() _loader;
  final bool fullSize;
  // the image is needed for the height calculation and the rendering, so it is only loaded once
  late final Future<List<int>> content = _loader().then((data) => _bytes = Uint8List.fromList(data));
  // known from the second time on, so a page does not flicker when it is turned
  Uint8List? _bytes;
  // set by the page layout so the rendered image matches the measured height
  double? maxHeight;

  ImageContent(this._loader, this.fullSize);

  /// Width by height of the picture.
  late final Future<double?> aspect = content.then((data) {
    final info = image.findDecoderForData(_bytes!)?.startDecode(_bytes!);
    return info == null || info.height == 0 ? null : info.width / info.height;
  });

  /// The picture as a whole page, without a margin.
  Widget renderPage() => _picture((bytes) => Image.memory(bytes, gaplessPlayback: true, fit: BoxFit.contain));

  @override
  Widget render() {
    return Padding(
        padding: fullSize
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(vertical: 10),
        child: _picture((bytes) {
          final Widget picture = Image.memory(bytes, gaplessPlayback: true);
          return maxHeight == null ? picture : ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight!),
            child: picture,
          );
        })
    );
  }

  Widget _picture(Widget Function(Uint8List bytes) show) {
    return FutureBuilder(
            future: content,
            initialData: _bytes,
            builder: (context, snapshot) {
              switch (_bytes != null ? ConnectionState.done : snapshot.connectionState) {
                case ConnectionState.none:
                  return const Placeholder();
                case ConnectionState.waiting:
                case ConnectionState.active:
                  return const Center(child: CircularProgressIndicator());
                case ConnectionState.done:
                  if (snapshot.hasError) {
                    return Text(snapshot.error.toString());
                  }
                  return show(_bytes!);
              }
            }
    );
  }
}
