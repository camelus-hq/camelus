import '../entities/blob_upload.dart';
import '../entities/mem_file.dart';

abstract class FileUploadRepository {
  Future<List<BlobUploadResult>> uploadMemFile(MemFile file);
  Future<List<RelayBroadcastResponse>> setFileUploadServers(
    List<String> servers,
  );
  Future<List<String>?> getFileUploadServers(List<String> pubkeys);
  Future<bool> isFileUploadServerOnline(String url);
  Future<String> checkUrl(String url);
}
