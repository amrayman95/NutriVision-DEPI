import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../errors/exceptions.dart';

abstract interface class ImageCompressionService {
  Future<Uint8List> compressImage(
    Uint8List rawBytes, {
    int maxDimension = 1024,
    int quality = 75,
  });
}

class DartImageCompressionService implements ImageCompressionService {
  const DartImageCompressionService();

  @override
  Future<Uint8List> compressImage(
    Uint8List rawBytes, {
    int maxDimension = 1024,
    int quality = 75,
  }) async {
    if (rawBytes.isEmpty) {
      throw const ImageProcessingException('الصورة فارغة ولا يمكن معالجتها.');
    }

    return compute(
      _compressInIsolate,
      _CompressionRequest(
        bytes: rawBytes,
        maxDimension: maxDimension,
        quality: quality,
      ),
    );
  }
}

class _CompressionRequest {
  const _CompressionRequest({
    required this.bytes,
    required this.maxDimension,
    required this.quality,
  });

  final Uint8List bytes;
  final int maxDimension;
  final int quality;
}

Uint8List _compressInIsolate(_CompressionRequest request) {
  final decoded = img.decodeImage(request.bytes);
  if (decoded == null) {
    throw const ImageProcessingException(
      'تنسيق الصورة غير مدعوم أو الملف تالف.',
    );
  }

  final oriented = img.bakeOrientation(decoded);
  final maxSide = math.max(oriented.width, oriented.height);

  final img.Image resized;
  if (maxSide > request.maxDimension) {
    if (oriented.width >= oriented.height) {
      resized = img.copyResize(oriented, width: request.maxDimension);
    } else {
      resized = img.copyResize(oriented, height: request.maxDimension);
    }
  } else {
    resized = oriented;
  }

  final encoded = img.encodeJpg(resized, quality: request.quality);
  return Uint8List.fromList(encoded);
}
