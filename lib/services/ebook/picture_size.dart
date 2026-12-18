import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:image/image.dart' as image;

/// Width and height of a picture as it is shown, without decoding its pixels: that takes seconds
/// for the large pictures of some books. Null if the file is no picture.
Size? readPictureSize(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  Size? size;
  try {
    size = _ofPng(data) ?? _ofJpeg(data);
  } on RangeError {
    // a broken file, the library may still find something
  }
  if (size == null) {
    try {
      final info = image.findDecoderForData(bytes)?.startDecode(bytes);
      if (info != null) size = Size(info.width.toDouble(), info.height.toDouble());
    } catch (_) {
      return null;
    }
  }
  return size == null || size.isEmpty ? null : size;
}

Size? _ofPng(ByteData data) {
  if (data.lengthInBytes < 24 || data.getUint32(0) != 0x89504E47 || data.getUint32(12) != 0x49484452) return null;
  return Size(data.getUint32(16).toDouble(), data.getUint32(20).toDouble());
}

Size? _ofJpeg(ByteData data) {
  if (data.lengthInBytes < 4 || data.getUint16(0) != 0xFFD8) return null;
  var turned = false;
  var at = 2;
  while (data.getUint8(at) == 0xFF) {
    final marker = data.getUint8(at + 1);
    if (marker == 0xFF) {
      at++; // filling
      continue;
    }
    // the frame header; C4, C8 and CC are something else
    if (marker >= 0xC0 && marker <= 0xCF && marker != 0xC4 && marker != 0xC8 && marker != 0xCC) {
      final height = data.getUint16(at + 5).toDouble(), width = data.getUint16(at + 7).toDouble();
      return turned ? Size(height, width) : Size(width, height);
    }
    if (marker == 0xDA || marker == 0xD9) return null;
    if (marker == 0xE1) turned = _isTurned(data, at + 4) || turned;
    at += 2 + data.getUint16(at + 2);
  }
  return null;
}

/// Whether the EXIF data at [start] lay the picture on its side.
bool _isTurned(ByteData data, int start) {
  try {
    if (data.getUint32(start) != 0x45786966) return false; // "Exif"
    final tiff = start + 6;
    final endian = data.getUint16(tiff) == 0x4949 ? Endian.little : Endian.big;
    final entries = tiff + data.getUint32(tiff + 4, endian);
    for (var i = 0; i < data.getUint16(entries, endian); i++) {
      final entry = entries + 2 + i * 12;
      if (data.getUint16(entry, endian) == 0x0112) return data.getUint16(entry + 8, endian) >= 5;
    }
  } on RangeError {
    // broken data, the picture is shown as it is
  }
  return false;
}
