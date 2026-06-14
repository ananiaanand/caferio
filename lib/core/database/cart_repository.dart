import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/cart_item.dart';
import 'package:uuid/uuid.dart';

class CartRepository extends ChangeNotifier {
  CartRepository._privateConstructor();
  static final CartRepository instance = CartRepository._privateConstructor();
  final _uuid = const Uuid();

  static const String _baseUrl = 'http://localhost:3000/api';
  
  // Local cache: Map<key, CartItem>
  final Map<String, CartItem> _cartCache = {};

  // For a real app, we'd fetch this when the user logs in.
  // For simplicity, we can fetch it when needed or just rely on local cache + sync.
  Future<void> fetchCartForUser(String email) async {
    try {
      final url = Uri.parse('$_baseUrl/cart/$email');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        for (var row in data) {
           _cartCache[row['id']] = CartItem(
             dishId: row['dishId'],
             quantity: row['quantity'],
             customization: row['customization'],
           );
        }
        notifyListeners();
      }
    } catch (e) {
      print('Error fetching cart: $e');
    }
  }

  void addToCart(String email, CartItem item) {
    final key = '${email}_${_uuid.v4()}';
    _cartCache[key] = item;
    notifyListeners();
    _syncAddToCart(email, key, item);
  }

  Future<void> _syncAddToCart(String email, String key, CartItem item) async {
    try {
      final url = Uri.parse('$_baseUrl/cart/$email');
      final headers = {'Content-Type': 'application/json'};
      final body = {
        'id': key,
        'dishId': item.dishId,
        'quantity': item.quantity,
        'customization': item.customization,
      };
      await http.post(url, headers: headers, body: jsonEncode(body));
    } catch (e) {
      print('Failed to sync addToCart: $e');
    }
  }

  void removeFromCart(String key) {
    _cartCache.remove(key);
    notifyListeners();
    _syncRemoveFromCart(key);
  }

  Future<void> _syncRemoveFromCart(String key) async {
    // We don't have the email here easily, but the backend API is /api/cart/:email/item/:id
    // Wait, the backend has /api/cart/:email/item/:id but it just deletes by ID.
    // Let's use a dummy email in the URL since it deletes by ID anyway.
    try {
      final url = Uri.parse('$_baseUrl/cart/dummy/item/$key');
      await http.delete(url);
    } catch (e) {
      print('Failed to sync removeFromCart: $e');
    }
  }

  Map<dynamic, CartItem> getCart(String email) {
    final Map<dynamic, CartItem> userCart = {};
    for (var key in _cartCache.keys) {
      if (key.startsWith(email)) {
        userCart[key] = _cartCache[key]!;
      }
    }
    return userCart;
  }

  void clearCart(String email) {
    final keysToDelete = _cartCache.keys.where((k) => k.startsWith(email)).toList();
    for (final k in keysToDelete) {
      _cartCache.remove(k);
    }
    notifyListeners();
    _syncClearCart(email);
  }

  Future<void> _syncClearCart(String email) async {
    try {
      final url = Uri.parse('$_baseUrl/cart/$email');
      await http.delete(url);
    } catch (e) {
      print('Failed to sync clearCart: $e');
    }
  }
}
