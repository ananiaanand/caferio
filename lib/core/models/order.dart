import 'cart_item.dart';

class Order {
  String id;
  String userEmail;
  List<CartItem> items;
  String status;
  double total;
  DateTime createdAt;
  DateTime? estimatedDelivery;

  Order({
    required this.id,
    required this.userEmail,
    required this.items,
    required this.status,
    required this.total,
    required this.createdAt,
    this.estimatedDelivery,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'],
      userEmail: json['userEmail'],
      items: (json['items'] as List).map((i) => CartItem.fromJson(i)).toList(),
      status: json['status'],
      total: json['total'] is int ? (json['total'] as int).toDouble() : json['total'],
      createdAt: DateTime.parse(json['createdAt']),
      estimatedDelivery: json['estimatedDelivery'] != null ? DateTime.parse(json['estimatedDelivery']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userEmail': userEmail,
      'items': items.map((i) => i.toJson()).toList(),
      'status': status,
      'total': total,
      'createdAt': createdAt.toIso8601String(),
      'estimatedDelivery': estimatedDelivery?.toIso8601String(),
    };
  }
}