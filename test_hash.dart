import 'dart:convert';

void main() {
  final pw = 'password123';
  final hash1 = _hash(pw);
  final hash2 = _hash(pw);
  print('hash1: $hash1, hash2: $hash2');
}

int _hash(String value) {
  var hash = 5381;
  for (final codeUnit in value.codeUnits) {
    hash = ((hash << 5) + hash) ^ codeUnit;
    hash &= 0x7FFFFFFF;
  }
  return hash;
}
