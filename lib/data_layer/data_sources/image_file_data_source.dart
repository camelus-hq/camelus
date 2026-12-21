import 'dart:io';

import '../../domain_layer/entities/mem_file.dart';
import '../../domain_layer/usecases/remove_image_metadata.dart';

class ImageFileDataSource {
  Future<MemFile> readImageFile(File file) async {
    final bytes = await file.readAsBytes();
    return RemoveImageMetadata.bytesToMemFile(bytes, fileName: file.path);
  }
}
