import 'package:flutter/material.dart';

class SharedNavDrawer extends StatelessWidget {
  final String activeRoute;
  final Function(String) onNavigate;

  const SharedNavDrawer({
    super.key,
    required this.activeRoute,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Colors.blue),
            child: Text('Caferio Admin'),
          ),
          ListTile(
            leading: const Icon(Icons.dashboard),
            title: const Text('Dashboard'),
            selected: activeRoute == '/manager',
            onTap: () => onNavigate('/manager'),
          ),
          ListTile(
            leading: const Icon(Icons.analytics),
            title: const Text('Analytics'),
            selected: activeRoute == '/analytics',
            onTap: () => onNavigate('/analytics'),
          ),
        ],
      ),
    );
  }
}
