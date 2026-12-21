import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../helpers/helpers.dart';
import '../entities/mem_file.dart';

class RemoveImageMetadata {
  /// Re-encodes image bytes without metadata.
  ///
  /// File access belongs in the data layer; the domain only handles bytes.
  static Future<MemFile> bytesToMemFile(
    Uint8List imageBytes, {
    required String fileName,
  }) async {
    try {
      img.Image? image = img.decodeImage(imageBytes);

      if (image == null) {
        throw Exception('Failed to decode image');
      }

      // Create a new image without metadata
      img.Image cleanImage = img.Image.from(image);

      // Determine the original format and encode accordingly
      String extension = fileName.split('.').last.toLowerCase();
      String mimeType;
      Uint8List cleanImageBytes;

      switch (extension) {
        case 'png':
          cleanImageBytes = Uint8List.fromList(img.encodePng(cleanImage));
          mimeType = 'image/png';
          break;
        case 'jpg':
        case 'jpeg':
          cleanImageBytes = Uint8List.fromList(
            img.encodeJpg(cleanImage, quality: 100),
          );
          mimeType = 'image/jpeg';
          break;

        case 'gif':
          cleanImageBytes = Uint8List.fromList(img.encodeGif(cleanImage));
          mimeType = 'image/gif';
          break;

        default:
          throw Exception('Unsupported image format: $extension');
      }

      final randomValues = Helpers().getSecureRandomString(10);

      return MemFile(
        bytes: cleanImageBytes,
        mimeType: mimeType,
        name: randomValues,
      );
    } catch (e) {
      if (!const bool.fromEnvironment('dart.vm.product')) {
        print('Error in bytesToMemFile: $e');
      }
      rethrow;
    }
  }
}
