import 'dart:convert';
import 'package:http/http.dart' as http;

class SyncRepository {
  Future<Map<String, dynamic>> pullChanges(
    String baseUrl,
    String lastSyncTimestamp, {
    String? authToken,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (authToken != null && authToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $authToken';
    }
    final response = await http.post(
      Uri.parse('$baseUrl/pull'),
      headers: headers,
      body: jsonEncode({'last_sync_timestamp': lastSyncTimestamp}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Fallo al recuperar datos de la nube: ${response.body}');
    }
  }

  Future<void> pushChanges(
    String baseUrl,
    Map<String, List<Map<String, dynamic>>> changes, {
    String? authToken,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (authToken != null && authToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $authToken';
    }
    final response = await http.post(
      Uri.parse('$baseUrl/push'),
      headers: headers,
      body: jsonEncode({'data': changes}),
    );

    if (response.statusCode != 200) {
      throw Exception('Fallo al subir datos a la nube: ${response.body}');
    }
  }
}
