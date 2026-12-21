/// Domain view of a Blossom upload response.
class BlobDescriptor {
  final String url;
  final String sha256;
  final int? size;
  final String? type;
  final DateTime uploaded;

  const BlobDescriptor({
    required this.url,
    required this.sha256,
    required this.size,
    required this.uploaded,
    this.type,
  });
}

class BlobUploadResult {
  final String serverUrl;
  final bool success;
  final BlobDescriptor? descriptor;
  final String? error;
  final int? statusCode;
  final String? reason;

  const BlobUploadResult({
    required this.serverUrl,
    required this.success,
    this.descriptor,
    this.error,
    this.statusCode,
    this.reason,
  });
}

class RelayBroadcastResponse {
  final String relayUrl;
  final bool okReceived;
  final bool broadcastSuccessful;
  final String msg;

  const RelayBroadcastResponse({
    required this.relayUrl,
    this.okReceived = false,
    this.broadcastSuccessful = false,
    this.msg = '',
  });
}
