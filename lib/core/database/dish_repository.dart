import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/dish.dart';

class DishRepository {
  DishRepository._privateConstructor();
  static final DishRepository instance = DishRepository._privateConstructor();

  static const String _baseUrl = 'http://localhost:3000/api';
  List<Dish> _dishes = [];

  Future<void> init() async {
    try {
      final url = Uri.parse('$_baseUrl/dishes');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _dishes = data.map((json) => Dish.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error fetching dishes: $e');
    }
  }

  List<Dish> getAllDishes() {
    return _dishes;
  }

  List<Dish> getDishesByCategory(String category) {
    if (category == 'all') {
      return getAllDishes();
    }
    return _dishes.where((dish) => dish.category == category).toList();
  }

  Dish? getDish(String id) {
    try {
      return _dishes.firstWhere((dish) => dish.id == id);
    } catch (e) {
      return null;
    }
  }

  // Not used right now but useful for managers
  Future<void> createOrUpdateDish(Dish dish) async {
    _dishes.removeWhere((d) => d.id == dish.id);
    _dishes.add(dish);
    final url = Uri.parse('$_baseUrl/dishes');
    final headers = {'Content-Type': 'application/json'};
    await http.post(url, headers: headers, body: jsonEncode(dish.toJson()));
  }
}
