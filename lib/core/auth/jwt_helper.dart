import 'dart:convert';
import 'package:crypto/crypto.dart';

class JwtHelper {
  // Secret key used for local JWT signature verification
  static const String _secretKey = "caferio_local_jwt_secret_key_123456789";

  /// Encodes a map payload into a signed JWT token
  static String createToken({
    required String email,
    required String role,
    required String name,
    Duration expiry = const Duration(days: 7),
  }) {
    final header = {
      'alg': 'HS256',
      'typ': 'JWT',
    };

    final payload = {
      'email': email,
      'role': role,
      'name': name,
      'exp': DateTime.now().add(expiry).millisecondsSinceEpoch ~/ 1000,
      'iat': DateTime.now().millisecondsSinceEpoch ~/ 1000,
    };

    final base64Header = _base64UrlEncode(jsonEncode(header));
    final base64Payload = _base64UrlEncode(jsonEncode(payload));
    
    final unsignedToken = '$base64Header.$base64Payload';
    final signature = _hmacSha256(unsignedToken, _secretKey);
    
    return '$unsignedToken.$signature';
  }

  /// Verifies the token signature and returns the payload if valid and not expired, otherwise returns null.
  static Map<String, dynamic>? verifyAndDecode(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      final headerPart = parts[0];
      final payloadPart = parts[1];
      final signaturePart = parts[2];

      // Verify signature
      final unsignedToken = '$headerPart.$payloadPart';
      final expectedSignature = _hmacSha256(unsignedToken, _secretKey);
      if (signaturePart != expectedSignature) {
        return null; // Invalid signature
      }

      // Decode payload
      final payloadStr = _base64UrlDecode(payloadPart);
      final payload = jsonDecode(payloadStr) as Map<String, dynamic>;

      // Check expiration
      final exp = payload['exp'] as int?;
      if (exp != null) {
        final expDateTime = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
        if (DateTime.now().isAfter(expDateTime)) {
          return null; // Expired
        }
      }

      return payload;
    } catch (_) {
      return null; // Token parsing failed
    }
  }

  // Helper: Base64Url encode without padding
  static String _base64UrlEncode(String input) {
    final bytes = utf8.encode(input);
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  // Helper: Base64Url decode with manual padding reconstruction if needed
  static String _base64UrlDecode(String input) {
    var normalized = input;
    final remainder = normalized.length % 4;
    if (remainder > 0) {
      normalized += '=' * (4 - remainder);
    }
    final bytes = base64Url.decode(normalized);
    return utf8.decode(bytes);
  }

  // Helper: HMAC-SHA256 signature generation (Base64Url format without padding)
  static String _hmacSha256(String message, String secret) {
    final keyBytes = utf8.encode(secret);
    final messageBytes = utf8.encode(message);
    final hmac = Hmac(sha256, keyBytes);
    final digest = hmac.convert(messageBytes);
    return base64Url.encode(digest.bytes).replaceAll('=', '');
  }
}
