import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../core/auth/auth_service.dart';
import '../../core/database/cart_repository.dart';
import '../../core/database/dish_repository.dart';
import '../../core/database/order_repository.dart';
import '../../core/models/cart_item.dart';
import '../../core/models/dish.dart';
import '../../core/models/order.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/app_image.dart';

class CartBottomSheet extends StatefulWidget {
  const CartBottomSheet({super.key});

  @override
  State<CartBottomSheet> createState() => _CartBottomSheetState();
}

class _CartBottomSheetState extends State<CartBottomSheet> {
  @override
  void initState() {
    super.initState();
    CartRepository.instance.addListener(_onCartChanged);
  }

  @override
  void dispose() {
    CartRepository.instance.removeListener(_onCartChanged);
    super.dispose();
  }

  void _onCartChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;
    if (user == null) return const SizedBox.shrink();

    final cartEntries = CartRepository.instance.getCart(user.email);
    final totalPrice = _calculateTotal(cartEntries);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 48,
              height: 6,
              decoration: BoxDecoration(
                color: AppColors.surfaceDim,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.marginMobile,
              vertical: 8,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Your Cart',
                  style: AppTheme.headlineMd(context).copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
                if (cartEntries.isNotEmpty)
                  TextButton.icon(
                    onPressed: () {
                      CartRepository.instance.clearCart(user.email);
                    },
                    icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                    label: const Text('Clear', style: TextStyle(color: AppColors.error)),
                  ),
              ],
            ),
          ),

          const Divider(height: 1, color: AppColors.outlineVariant),

          // Cart items list
          if (cartEntries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 64),
              child: Column(
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 72,
                    color: AppColors.secondary.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Your cart is empty',
                    style: TextStyle(
                      color: AppColors.secondary,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Add delicious dishes to get started!',
                    style: TextStyle(
                      color: AppColors.secondaryFixedDim,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.marginMobile,
                  vertical: 12,
                ),
                itemCount: cartEntries.length,
                separatorBuilder: (_, __) => const Divider(
                  height: 24,
                  color: AppColors.outlineVariant,
                ),
                itemBuilder: (context, index) {
                  final key = cartEntries.keys.elementAt(index);
                  final item = cartEntries[key]!;
                  return _buildCartItemTile(context, key.toString(), item);
                },
              ),
            ),

          // Bottom checkout bar
          if (cartEntries.isNotEmpty) ...[
            const Divider(height: 1, color: AppColors.outlineVariant),
            Container(
              padding: const EdgeInsets.all(AppSpacing.marginMobile),
              decoration: const BoxDecoration(
                color: AppColors.surface,
              ),
              child: Column(
                children: [
                  // Price breakdown
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${cartEntries.length} item${cartEntries.length > 1 ? 's' : ''}',
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        '₹${totalPrice.toStringAsFixed(2)}',
                        style: AppTheme.headlineMd(context).copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Place Order button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () => _placeOrder(context, user, cartEntries, totalPrice),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.receipt_long, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Place Order',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCartItemTile(BuildContext context, String key, CartItem item) {
    final dish = DishRepository.instance.getDish(item.dishId);
    final dishName = dish?.name ?? item.dishId;
    final dishImage = dish?.imageUrl ?? '';
    final dishPrice = dish?.price ?? 0.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Dish image
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 64,
            height: 64,
            child: dishImage.isNotEmpty
                ? AppImage.widget(dishImage, fit: BoxFit.cover)
                : Container(
                    color: AppColors.surfaceContainerLow,
                    child: const Icon(Icons.fastfood, color: AppColors.secondary),
                  ),
          ),
        ),
        const SizedBox(width: 14),
        // Info
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dishName,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              if (item.customization.isNotEmpty)
                Text(
                  item.customization,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    '₹${(dishPrice * item.quantity).toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '×${item.quantity}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Remove button
        IconButton(
          onPressed: () {
            CartRepository.instance.removeFromCart(key);
          },
          icon: const Icon(Icons.close, size: 18),
          color: AppColors.secondary,
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(4),
        ),
      ],
    );
  }

  double _calculateTotal(Map<dynamic, CartItem> cart) {
    double total = 0;
    for (final item in cart.values) {
      final dish = DishRepository.instance.getDish(item.dishId);
      final price = dish?.price ?? 0;
      total += price * item.quantity;
    }
    return total;
  }

  void _placeOrder(
    BuildContext context,
    CaferioUser user,
    Map<dynamic, CartItem> cartEntries,
    double totalPrice,
  ) {
    // Create an Order from the cart items
    final orderId = const Uuid().v4().substring(0, 8).toUpperCase();
    final orderItems = cartEntries.values.map((ci) {
      return CartItem(
        dishId: ci.dishId,
        quantity: ci.quantity,
        customization: ci.customization,
      );
    }).toList();

    final order = Order(
      id: orderId,
      userEmail: user.email,
      items: orderItems,
      status: 'Preparing',
      total: totalPrice,
      createdAt: DateTime.now(),
      estimatedDelivery: DateTime.now().add(const Duration(minutes: 30)),
    );

    OrderRepository.instance.createOrder(order);
    CartRepository.instance.clearCart(user.email);

    // Close the sheet
    Navigator.pop(context);

    // Navigate to orders tab
    if (context.mounted) {
      context.go('/orders');

      // Show success snackbar
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text('Order #$orderId placed successfully!'),
            ],
          ),
          backgroundColor: const Color(0xFF2E7D32),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }
}
