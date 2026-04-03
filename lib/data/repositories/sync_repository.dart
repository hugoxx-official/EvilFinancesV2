import 'dart:convert';
import 'package:http/http.dart' as http;

class SyncRepository {
  Future<Map<String, dynamic>> pullChanges(String baseUrl, String lastSyncTimestamp) async {
    final response = await http.post(
      Uri.parse('$baseUrl/pull'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'last_sync_timestamp': lastSyncTimestamp}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Fallo al recuperar datos de la nube: ${response.body}');
    }
  }

  Future<void> pushChanges(String baseUrl, Map<String, List<Map<String, dynamic>>> changes) async {
    final response = await http.post(
      Uri.parse('$baseUrl/push'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'data': changes}),
    );

    if (response.statusCode != 200) {
      throw Exception('Fallo al subir datos a la nube: ${response.body}');
    }
  }
}
