import 'dart:typed_data';

import 'package:flutter/material.dart';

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

  @override
  Widget render() {
    return Padding(
        padding: fullSize
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(vertical: 10),
        child: FutureBuilder(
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
                  Widget image = Image.memory(_bytes!, gaplessPlayback: true);
                  if (maxHeight != null) {
                    image = ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: maxHeight!),
                      child: image,
                    );
                  }
                  return image;
              }
            }
        )
    );
  }
}