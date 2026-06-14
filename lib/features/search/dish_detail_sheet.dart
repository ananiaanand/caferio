import 'package:flutter/material.dart';
import '../../core/auth/auth_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/app_image.dart';

class DishDetailSheet extends StatefulWidget {
  final String name;
  final double price;
  final String description;
  final String imageUrl;

  const DishDetailSheet({
    super.key,
    required this.name,
    required this.price,
    required this.description,
    required this.imageUrl,
  });

  @override
  State<DishDetailSheet> createState() => _DishDetailSheetState();
}

class _DishDetailSheetState extends State<DishDetailSheet> {
  int _quantity = 1;
  final Map<String, double> _extras = {
    'Extra Bacon': 50.00,
    'Extra Cheese': 30.00,
    'Avocado': 40.00,
  };
  final Set<String> _selectedExtras = {'Extra Bacon'};

  double get _totalPrice {
    double base = widget.price;
    for (var extra in _selectedExtras) {
      base += _extras[extra] ?? 0.0;
    }
    return base * _quantity;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Stack(
        children: [
          // Scrollable Content
          Positioned.fill(
            bottom: 84, // Space for bottom action bar
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Drag Handle Area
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

                  // Hero Image
                  Container(
                    height: 256,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      image: DecorationImage(
                        image: AppImage.provider(widget.imageUrl),
                        fit: BoxFit.cover,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          top: 16,
                          right: 16,
                          child: CircleAvatar(
                            backgroundColor: AppColors.surface.withValues(alpha: 0.8),
                            child: IconButton(
                              icon: const Icon(Icons.close, color: AppColors.onSurface),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ),
                        ),
                        if (AuthService.instance.currentUser?.role == UserRole.user)
                          Positioned(
                            top: 16,
                            left: 16,
                            child: CircleAvatar(
                              backgroundColor: AppColors.surface.withValues(alpha: 0.8),
                              child: IconButton(
                                icon: Icon(
                                  AuthService.instance.currentUser?.favorites.contains(widget.name) == true
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: AuthService.instance.currentUser?.favorites.contains(widget.name) == true
                                      ? Colors.red
                                      : AppColors.onSurface,
                                ),
                                onPressed: () {
                                  setState(() {
                                    AuthService.instance.toggleFavorite(widget.name);
                                  });
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Product Info
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.marginMobile),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                widget.name,
                                style: AppTheme.headlineLgMobile(context).copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                             Text(
                              '₹${widget.price.toStringAsFixed(2)}',
                              style: AppTheme.headlineMd(context).copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          widget.description,
                          style: TextStyle(
                            color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Extras Customization Section
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.marginMobile),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Extras',
                          style: AppTheme.headlineMd(context).copyWith(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ..._extras.entries.map((entry) {
                          final isChecked = _selectedExtras.contains(entry.key);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12.0),
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  if (isChecked) {
                                    _selectedExtras.remove(entry.key);
                                  } else {
                                    _selectedExtras.add(entry.key);
                                  }
                                });
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerLowest,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isChecked ? AppColors.primary : AppColors.outlineVariant.withValues(alpha: 0.5),
                                    width: isChecked ? 2 : 1,
                                  ),
                                ),
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: isChecked ? AppColors.primary : Colors.transparent,
                                        border: Border.all(
                                          color: isChecked ? AppColors.primary : AppColors.outline,
                                          width: 2,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: isChecked
                                          ? const Icon(
                                              Icons.check,
                                              color: Colors.white,
                                              size: 16,
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Text(
                                        entry.key,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.onSurface,
                                        ),
                                      ),
                                    ),
                                     Text(
                                       '+₹${entry.value.toStringAsFixed(2)}',
                                       style: const TextStyle(
                                         color: AppColors.onSurfaceVariant,
                                         fontWeight: FontWeight.bold,
                                       ),
                                     ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Fixed Bottom Action Bar
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(color: AppColors.outlineVariant, width: 1),
                ),
              ),
              padding: const EdgeInsets.all(AppSpacing.marginMobile),
              child: Row(
                children: [
                  // Quantity Selector
                  Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            if (_quantity > 1) {
                              setState(() {
                                _quantity--;
                              });
                            }
                          },
                          icon: const Icon(Icons.remove, color: AppColors.onSurface),
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        Text(
                          '$_quantity',
                          style: AppTheme.headlineMd(context).copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              _quantity++;
                            });
                          },
                          icon: const Icon(Icons.add, color: AppColors.onSurface),
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Add to Order Button
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context, {
                            'quantity': _quantity,
                            'extras': _selectedExtras.toList(),
                            'total': _totalPrice,
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Add to Order',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 1,
                              height: 16,
                              color: AppColors.onPrimary.withValues(alpha: 0.3),
                            ),
                            const SizedBox(width: 8),
                             Text(
                              '₹${_totalPrice.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
