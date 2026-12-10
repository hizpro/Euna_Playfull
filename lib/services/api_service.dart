import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/catalog.dart';
class ApiService {
  static const String _baseUrl = 'https://api.hezekiahteam.com/euna/v1';
  final http.Client _client;
  int _lastSyncVersion = 0;
  ApiService({http.Client? client}) : _client = client ?? http.Client();
  Future<CatalogResponse> fetchCatalog({int since = 0}) async {
    final uri = Uri.parse('$_baseUrl/catalog?since=$since');
    final response = await _client.get(uri, headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw ApiException('Gagal: ${response.statusCode}', statusCode: response.statusCode);
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final catalog = CatalogResponse.fromJson(json);
    _lastSyncVersion = catalog.catalogVersion;
    return catalog;
  }
  int get lastSyncVersion => _lastSyncVersion;
  void dispose() { _client.close(); }
}
class ApiException implements Exception {
  final String message; final int? statusCode;
  ApiException(this.message, {this.statusCode});
  @override String toString() => 'ApiException: $message ($statusCode)';
}
