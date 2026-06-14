import 'package:flutter/material.dart';

class SharedStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const SharedStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Icon(icon),
            Text(value),
            Text(label),
          ],
        ),
      ),
    );
  }
}
