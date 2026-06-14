class Dish {
  String id;
  String name;
  double price;
  double rating;
  bool isVeg;
  String category;
  String imageUrl;
  String description;

  Dish({
    required this.id,
    required this.name,
    required this.price,
    required this.rating,
    required this.isVeg,
    required this.category,
    required this.imageUrl,
    required this.description,
  });

  factory Dish.fromJson(Map<String, dynamic> json) {
    return Dish(
      id: json['id'] ?? json['name'].toString().toLowerCase().replaceAll(' ', '_'),
      name: json['name'],
      price: json['price'] is int ? (json['price'] as int).toDouble() : json['price'],
      rating: json['rating'] is int ? (json['rating'] as int).toDouble() : json['rating'],
      isVeg: json['isVeg'] == 1 || json['isVeg'] == true,
      category: json['category'] ?? 'uncategorized',
      imageUrl: json['imageUrl'] ?? '',
      description: json['description'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'rating': rating,
      'isVeg': isVeg ? 1 : 0,
      'category': category,
      'imageUrl': imageUrl,
      'description': description,
    };
  }
}
