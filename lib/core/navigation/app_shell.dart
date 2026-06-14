import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../auth/auth_service.dart';
import '../theme/app_colors.dart';
import '../database/cart_repository.dart';
import '../../features/cart/cart_bottom_sheet.dart';

class AppShell extends StatelessWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([AuthService.instance, CartRepository.instance]),
      builder: (context, _) {
        final double screenWidth = MediaQuery.of(context).size.width;
        final bool isDesktop = screenWidth >= 768;

        final String currentLocation = GoRouterState.of(context).uri.toString();

        final user = AuthService.instance.currentUser;
        final isRegularUser = user?.role == UserRole.user;
        final cartCount = isRegularUser
            ? CartRepository.instance.getCart(user!.email).length
            : 0;

        return Scaffold(
          body: child,
          bottomNavigationBar: _buildBottomNavBar(context, currentLocation),
          floatingActionButton: isRegularUser
              ? _buildCartFab(context, cartCount)
              : null,
        );
      },
    );
  }

  Widget _buildCartFab(BuildContext context, int cartCount) {
    return FloatingActionButton(
      onPressed: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const CartBottomSheet(),
        );
      },
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.onPrimary,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Badge(
        isLabelVisible: cartCount > 0,
        label: Text(
          '$cartCount',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFF2E7D32),
        child: const Icon(Icons.shopping_cart_outlined, size: 26),
      ),
    );
  }

  Widget _buildSidebar(BuildContext context, String currentLocation) {
    return Container(
      width: 280,
      color: AppColors.surfaceContainerLowest,
      child: Column(
        children: [
          // Sidebar Header
          Container(
            padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.restaurant_menu,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Caferio',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    Text(
                      'Management Suite',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.normal,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
          const SizedBox(height: 16),
          // Nav Items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildSidebarHeader('Discovery & User'),
                _buildSidebarItem(context, currentLocation, '/home', Icons.home_outlined, Icons.home, 'Home Discover'),
                _buildSidebarItem(context, currentLocation, '/search', Icons.search, Icons.search, 'Search Dishes'),
                _buildSidebarItem(context, currentLocation, '/orders', Icons.receipt_long_outlined, Icons.receipt_long, 'Active Orders'),
                _buildSidebarItem(context, currentLocation, '/profile', Icons.person_outline, Icons.person, 'User Profile'),
                if (AuthService.instance.currentUser?.role != UserRole.user) ...[
                  const SizedBox(height: 16),
                  _buildSidebarHeader('Operations & Metrics'),
                  _buildSidebarItem(context, currentLocation, '/kitchen', Icons.soup_kitchen_outlined, Icons.soup_kitchen, 'Live Kitchen'),
                  _buildSidebarItem(context, currentLocation, '/manager', Icons.dashboard_customize_outlined, Icons.dashboard_customize, 'Manager Feed'),
                  _buildSidebarItem(context, currentLocation, '/analytics', Icons.analytics_outlined, Icons.analytics, 'Profit Analytics'),
                ],
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
          // Sidebar Footer
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: _buildSidebarItem(
              context,
              currentLocation,
              '/login',
              Icons.logout,
              Icons.logout,
              'Log Out',
              isLogout: true,
              onTap: () async {
                await AuthService.instance.logout();
                if (context.mounted) context.go('/login');
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: AppColors.secondary,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSidebarItem(
    BuildContext context,
    String currentLocation,
    String route,
    IconData inactiveIcon,
    IconData activeIcon,
    String label, {
    bool isLogout = false,
    Future<void> Function()? onTap,
  }) {
    final bool isActive = currentLocation == route;
    final Color itemColor = isLogout
        ? AppColors.error
        : isActive
            ? AppColors.primary
            : AppColors.onSurface;

    final Color bgColor = isActive ? AppColors.primaryFixed : Colors.transparent;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: InkWell(
        onTap: onTap ?? () => context.go(route),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(
                isActive ? activeIcon : inactiveIcon,
                color: itemColor,
                size: 24,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: itemColor,
                        fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavBar(BuildContext context, String currentLocation) {
    final role = AuthService.instance.currentUser?.role ?? UserRole.user;

    if (role == UserRole.kitchenStaff) {
      return const SizedBox.shrink();
    }

    if (role == UserRole.admin) {
      int activeIndex = 0;
      if (currentLocation == '/manager') {
        activeIndex = 0;
      } else if (currentLocation == '/analytics') {
        activeIndex = 1;
      }
      return Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(
            top: BorderSide(color: AppColors.outlineVariant, width: 1),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x0C000000),
              blurRadius: 20,
              offset: Offset(0, -4),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildBottomNavItem(context, activeIndex == 0, '/manager', Icons.dashboard_customize_outlined, Icons.dashboard_customize, 'Manager'),
            _buildBottomNavItem(context, activeIndex == 1, '/analytics', Icons.analytics_outlined, Icons.analytics, 'Analytics'),
          ],
        ),
      );
    }

    // Default / User role
    int activeIndex = 0;
    if (currentLocation == '/home') {
      activeIndex = 0;
    } else if (currentLocation == '/search') {
      activeIndex = 1;
    } else if (currentLocation == '/orders') {
      activeIndex = 2;
    } else if (currentLocation == '/profile') {
      activeIndex = 3;
    }

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.outlineVariant, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x0C000000),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildBottomNavItem(context, activeIndex == 0, '/home', Icons.home_outlined, Icons.home, 'Home'),
          _buildBottomNavItem(context, activeIndex == 1, '/search', Icons.search, Icons.search, 'Search'),
          _buildBottomNavItem(context, activeIndex == 2, '/orders', Icons.receipt_long_outlined, Icons.receipt_long, 'Orders'),
          _buildBottomNavItem(context, activeIndex == 3, '/profile', Icons.person_outline, Icons.person, 'Profile'),
        ],
      ),
    );
  }

  Widget _buildBottomNavItem(
    BuildContext context,
    bool isActive,
    String route,
    IconData inactiveIcon,
    IconData activeIcon,
    String label,
  ) {
    return InkWell(
      onTap: () {
        context.go(route);
      },
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : inactiveIcon,
              color: isActive ? AppColors.onPrimaryContainer : AppColors.secondary,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: isActive ? AppColors.onPrimaryContainer : AppColors.secondary,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
