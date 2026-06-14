class CartItem {
  String dishId;
  int quantity;
  String customization;

  CartItem({
    required this.dishId,
    required this.quantity,
    required this.customization,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      dishId: json['dishId'],
      quantity: json['quantity'],
      customization: json['customization'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dishId': dishId,
      'quantity': quantity,
      'customization': customization,
    };
  }
}
