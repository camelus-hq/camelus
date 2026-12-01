import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../data_layer/data_sources/http_request_data_source.dart';

final httpRequestProvider = Provider<HttpRequestService>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return HttpRequestService(HttpRequestDataSource(client));
});

class HttpResponse {
  final int statusCode;
  final String body;

  const HttpResponse({required this.statusCode, required this.body});
}

class HttpRequestService {
  final HttpRequestDataSource _dataSource;

  HttpRequestService(this._dataSource);

  Future<HttpResponse> postRequest(
    String url, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final response = await _dataSource.postRequest(
      url,
      headers: headers,
      body: body,
    );
    return HttpResponse(statusCode: response.statusCode, body: response.body);
  }
}
