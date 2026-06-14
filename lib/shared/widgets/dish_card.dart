import 'package:flutter/material.dart';

class SharedDishCard extends StatelessWidget {
  final String name;
  final double price;
  final String imageUrl;
  final VoidCallback onTap;

  const SharedDishCard({
    super.key,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Image.network(imageUrl, height: 100, fit: BoxFit.cover),
            Text(name),
            Text('₹${price.toStringAsFixed(2)}'),
          ],
        ),
      ),
    );
  }
}
