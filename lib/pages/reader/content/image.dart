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

  /// The size of the picture in its own pixels.
  late final Future<Size?> dimensions = content.then((data) {
    final info = image.findDecoderForData(_bytes!)?.startDecode(_bytes!);
    return info == null || info.width == 0 || info.height == 0
        ? null
        : _dimensions = Size(info.width.toDouble(), info.height.toDouble());
  });
  Size? _dimensions;

  /// Width by height of the picture.
  Future<double?> get aspect => dimensions.then((size) => size?.aspectRatio);

  /// The picture in a column that scrolls. Its room is known before it is shown, so nothing jumps.
  /// With [fill] it is as wide as the column, otherwise at most as large as it is and [maxHeight].
  Widget renderInColumn({bool fill = false, double maxHeight = double.infinity, double aspect = .7}) => FutureBuilder(
    future: dimensions,
    initialData: _dimensions,
    builder: (context, snapshot) {
      final Size size = _dimensions ?? Size(1000 * aspect, 1000);
      return Center(
        child: ConstrainedBox(
          constraints: fill ? const BoxConstraints() : BoxConstraints(maxWidth: size.width, maxHeight: maxHeight),
          child: AspectRatio(aspectRatio: size.aspectRatio, child: renderPage()),
        ),
      );
    },
  );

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
