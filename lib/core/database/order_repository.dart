import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/order.dart';

class OrderRepository {
  OrderRepository._privateConstructor();
  static final OrderRepository instance = OrderRepository._privateConstructor();

  static const String _baseUrl = 'http://localhost:3000/api';
  List<Order> _orders = [];

  Future<void> init() async {
    try {
      final url = Uri.parse('$_baseUrl/orders');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _orders = data.map((json) => Order.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error fetching orders: $e');
    }
  }

  void createOrder(Order order) {
    _orders.add(order);
    _syncCreateOrder(order);
  }

  Future<void> _syncCreateOrder(Order order) async {
    try {
      final url = Uri.parse('$_baseUrl/orders');
      final headers = {'Content-Type': 'application/json'};
      await http.post(url, headers: headers, body: jsonEncode(order.toJson()));
    } catch (e) {
      print('Failed to sync createOrder: $e');
    }
  }

  List<Order> getOrdersForUser(String email) {
    return _orders.where((order) => order.userEmail == email).toList();
  }

  void updateOrderStatus(String id, String status) {
    final idx = _orders.indexWhere((o) => o.id == id);
    if (idx != -1) {
      _orders[idx].status = status;
      _syncUpdateStatus(id, status);
    }
  }

  Future<void> _syncUpdateStatus(String id, String status) async {
    try {
      final url = Uri.parse('$_baseUrl/orders/$id/status');
      final headers = {'Content-Type': 'application/json'};
      await http.put(url, headers: headers, body: jsonEncode({'status': status}));
    } catch (e) {
      print('Failed to sync updateOrderStatus: $e');
    }
  }

  List<Order> getAllOrders() {
    return _orders;
  }
}
