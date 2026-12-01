import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:image/image.dart' as img;

class CameraMediaService {
  CameraMediaService._();

  static Future<String> preparePhoto(String path, double ratio) {
    return compute(_cropPhoto, (path: path, ratio: ratio));
  }

  static Future<void> savePhoto(String path) async {
    await Gal.putImage(path);
  }

  static Future<void> saveVideo(String path) async {
    await Gal.putVideo(path);
  }

  static Future<void> openGallery() async {
    await Gal.open();
  }
}

String _cropPhoto(({String path, double ratio}) request) {
  final source = File(request.path);

  final decoded = img.decodeImage(source.readAsBytesSync());

  if (decoded == null) {
    throw StateError('Gambar tidak dapat diproses.');
  }

  final oriented = img.bakeOrientation(decoded);

  final isLandscape = oriented.width >= oriented.height;

  final targetRatio = isLandscape ? request.ratio : 1 / request.ratio;

  final currentRatio = oriented.width / oriented.height;

  int width = oriented.width;
  int height = oriented.height;

  if (currentRatio > targetRatio) {
    width = (height * targetRatio).round().clamp(1, oriented.width).toInt();
  } else {
    height = (width / targetRatio).round().clamp(1, oriented.height).toInt();
  }

  final cropped = img.copyCrop(
    oriented,
    x: (oriented.width - width) ~/ 2,
    y: (oriented.height - height) ~/ 2,
    width: width,
    height: height,
  );

  final separator = Platform.pathSeparator;

  final output = File(
    '${source.parent.path}$separator'
    'DC_${DateTime.now().microsecondsSinceEpoch}.jpg',
  );

  output.writeAsBytesSync(img.encodeJpg(cropped, quality: 96));

  return output.path;
}
