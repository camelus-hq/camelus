import 'package:ndk/entities.dart' as ndk_entities;

import '../../domain_layer/entities/blob_upload.dart';
import '../../domain_layer/entities/mem_file.dart';
import '../../domain_layer/repositories/upload_file_repository.dart';
import '../data_sources/dart_ndk_source.dart';
import '../data_sources/http_request_data_source.dart';
import '../models/mem_file_model.dart';

class FileUploadRepositoryImpl implements FileUploadRepository {
  final DartNdkSource dartNdkSource;
  final HttpRequestDataSource httpRequest;

  FileUploadRepositoryImpl({
    required this.dartNdkSource,
    required this.httpRequest,
  });

  @override
  Future<List<BlobUploadResult>> uploadMemFile(MemFile memFile) async {
    final model = MemFileModel.fromMemFile(memFile);
    final results = await dartNdkSource.dartNdk.files.upload(
      file: model.toNdk(),
    );

    return results.map(_mapUploadResult).toList();
  }

  BlobUploadResult _mapUploadResult(ndk_entities.BlobUploadResult result) {
    final descriptor = result.descriptor;
    return BlobUploadResult(
      serverUrl: result.serverUrl,
      success: result.success,
      descriptor: descriptor == null
          ? null
          : BlobDescriptor(
              url: descriptor.url,
              sha256: descriptor.sha256,
              size: descriptor.size,
              type: descriptor.type,
              uploaded: descriptor.uploaded,
            ),
      error: result.error,
      statusCode: result.statusCode,
      reason: result.reason,
    );
  }

  @override
  Future<List<RelayBroadcastResponse>> setFileUploadServers(
    List<String> servers,
  ) async {
    final responses = await dartNdkSource.dartNdk.blossomUserServerList
        .publishUserServerList(serverUrlsOrdered: servers);

    return responses
        .map(
          (response) => RelayBroadcastResponse(
            relayUrl: response.relayUrl,
            okReceived: response.okReceived,
            broadcastSuccessful: response.broadcastSuccessful,
            msg: response.msg,
          ),
        )
        .toList();
  }

  @override
  Future<List<String>?> getFileUploadServers(List<String> pubkeys) {
    return dartNdkSource.dartNdk.blossomUserServerList.getUserServerList(
      pubkeys: pubkeys,
    );
  }

  @override
  Future<bool> isFileUploadServerOnline(String url) async {
    try {
      final result = await httpRequest.getRequest(url);
      return result.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String> checkUrl(String url) {
    return dartNdkSource.dartNdk.files.checkUrl(url: url);
  }
}
