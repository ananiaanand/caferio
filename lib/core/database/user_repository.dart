import 'package:http/http.dart' as http;

class UserRepository {
  UserRepository._privateConstructor();
  static final UserRepository instance = UserRepository._privateConstructor();

  static const String _baseUrl = 'http://localhost:3000/api';

  Future<void> init() async {
    // No-op for REST API
  }

  Future<void> saveUser(String email, String userJson) async {
    final exists = await userExists(email);
    final url = Uri.parse('$_baseUrl/users${exists ? '/$email' : ''}');
    final headers = {'Content-Type': 'application/json'};
    
    // Auth service passes full JSON string. Backend expects body as JSON.
    // If saving (exists=true), it's a PUT. If creating, it's a POST.
    final http.Response response;
    if (exists) {
      response = await http.put(url, headers: headers, body: userJson);
    } else {
      response = await http.post(url, headers: headers, body: userJson);
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to save user: ${response.statusCode} ${response.body}');
    }
  }

  Future<String?> getUser(String email) async {
    final url = Uri.parse('$_baseUrl/users/$email');
    final response = await http.get(url);
    if (response.statusCode == 200) {
      return response.body;
    }
    return null;
  }

  Future<bool> userExists(String email) async {
    final url = Uri.parse('$_baseUrl/users/$email');
    final response = await http.get(url);
    return response.statusCode == 200;
  }
}
