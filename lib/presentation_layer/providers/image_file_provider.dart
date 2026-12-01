import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data_layer/data_sources/image_file_data_source.dart';
import '../../domain_layer/entities/mem_file.dart';

final imageFileProvider = Provider<ImageFileService>((ref) {
  return ImageFileService();
});

class ImageFileService {
  final ImageFileDataSource _dataSource = ImageFileDataSource();

  Future<MemFile> readImageFile(File file) => _dataSource.readImageFile(file);
}
