import '../entities/blob_upload.dart';
import '../entities/mem_file.dart';
import '../repositories/upload_file_repository.dart';

class FileUpload {
  final FileUploadRepository fileUploadRepository;

  FileUpload(this.fileUploadRepository);

  Future<List<BlobUploadResult>> uploadImage(MemFile file) async {
    return await fileUploadRepository.uploadMemFile(file);
  }

  Future<List<RelayBroadcastResponse>> setFileUploadServers(
    List<String> servers,
  ) {
    return fileUploadRepository.setFileUploadServers(servers);
  }

  Future<List<String>?> getFileUploadServers(List<String> pubkeys) {
    return fileUploadRepository.getFileUploadServers(pubkeys);
  }

  Future<bool> isFileUploadServerOnline(String url) {
    return fileUploadRepository.isFileUploadServerOnline(url);
  }

  Future<String> checkUrl(String url) {
    return fileUploadRepository.checkUrl(url);
  }
}
