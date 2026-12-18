import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:kuebiko_web_client/services/ebook/picture_size.dart';

void main() {
  final picture = image.Image(width: 30, height: 50);

  test('the size of every common kind of picture is read', () {
    expect(readPictureSize(image.encodePng(picture)), const Size(30, 50));
    expect(readPictureSize(image.encodeJpg(picture)), const Size(30, 50));
    expect(readPictureSize(image.encodeGif(picture)), const Size(30, 50));
  });

  test('a photo that lies on its side has the size it is shown in', () {
    final turned = image.Image(width: 30, height: 50)..exif.imageIfd.orientation = 6;
    final file = image.encodeJpg(turned);
    expect(readPictureSize(file), const Size(50, 30));
    final shown = image.decodeJpg(file)!;
    expect(Size(shown.width.toDouble(), shown.height.toDouble()), const Size(50, 30));
  });

  test('the pixels are not needed', () {
    final file = image.encodePng(image.Image(width: 300, height: 500));
    expect(readPictureSize(Uint8List.sublistView(file, 0, 40)), const Size(300, 500));
  });

  test('a broken file has no size', () {
    expect(readPictureSize(Uint8List(0)), isNull);
    expect(readPictureSize(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 4])), isNull);
    expect(readPictureSize(Uint8List.fromList('<html>not found</html>'.codeUnits)), isNull);
  });
}
