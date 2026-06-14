import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/auth_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/app_image.dart';
import '../../core/database/dish_repository.dart';
import '../../core/database/cart_repository.dart';
import '../../core/database/order_repository.dart';
import '../../core/models/cart_item.dart';
import '../../core/ml/recommendation_engine.dart';
import 'dish_detail_sheet.dart';

class SearchScreen extends StatefulWidget {
  final bool isHomeOnly;

  const SearchScreen({super.key, this.isHomeOnly = false});

  static List<Map<String, dynamic>> get dishes {
    return DishRepository.instance.getAllDishes().map((d) => {
      'name': d.name,
      'price': d.price,
      'rating': d.rating,
      'isVeg': d.isVeg,
      'category': d.category,
      'imageUrl': d.imageUrl,
      'description': d.description,
    }).toList();
  }

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _activeCategory = 'all';
  String _dietaryFilter = 'all'; // 'all', 'veg', 'non-veg'
  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, String>> _categories = [
    {
      'name': 'Burgers',
      'imageUrl': 'assets/images/salad1.png'
    },
    {
      'name': 'Pizza',
      'imageUrl': 'assets/images/smash_burger.png'
    },
    {
      'name': 'Sushi',
      'imageUrl': 'assets/images/pizza2.png'
    },
    {
      'name': 'Healthy',
      'imageUrl': 'assets/images/tandoori ckn.jpg'
    },
  ];



  @override
  void initState() {
    super.initState();
    AuthService.instance.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_onAuthChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _openDishDetails(String name, double price, String description, String imageUrl) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DishDetailSheet(
        name: name,
        price: price,
        description: description,
        imageUrl: imageUrl,
      ),
    );

    if (result != null && mounted) {
      final user = AuthService.instance.currentUser;
      if (user != null && user.role == UserRole.user) {
        final dishId = name.toLowerCase().replaceAll(' ', '_');
        final quantity = result['quantity'] as int;
        final extras = (result['extras'] as List).cast<String>();
        final customization = extras.isNotEmpty ? extras.join(', ') : '';

        CartRepository.instance.addToCart(
          user.email,
          CartItem(
            dishId: dishId,
            quantity: quantity,
            customization: customization,
          ),
        );

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Text('$quantity × $name added to cart'),
              ],
            ),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isHomeOnly) {
      return _buildDiscoverScreen(context);
    } else {
      return _buildSearchScreen(context);
    }
  }

  // --- DISCOVER / HOME SCREEN FLOW ---
  Widget _buildDiscoverScreen(BuildContext context) {
    // Filter dishes based on selected category and dietary preference
    final filteredDishes = SearchScreen.dishes.where((dish) {
      final matchesCategory = _activeCategory == 'all' || dish['category'] == _activeCategory;
      final matchesDietary = _dietaryFilter == 'all' ||
          (_dietaryFilter == 'veg' && dish['isVeg'] == true) ||
          (_dietaryFilter == 'non-veg' && dish['isVeg'] == false);
      return matchesCategory && matchesDietary;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 1,
        titleSpacing: 16,
        leadingWidth: 56,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: CircleAvatar(
            backgroundColor: AppColors.surfaceContainerLow,
            child: IconButton(
              icon: const Icon(Icons.menu, color: AppColors.primary),
              onPressed: () => context.go('/landing'),
            ),
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/logo.png', height: 32),
            const SizedBox(width: 8),
            Text(
              'Caferio',
              style: AppTheme.headlineMd(context).copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: InkWell(
              onTap: () => context.go('/profile'),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.outlineVariant, width: 1),
                ),
                child: ClipOval(
                  child: const Icon(
                    Icons.person,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            // You Might Like Section
            _buildYouMightLike(context),
            const SizedBox(height: AppSpacing.lg),

            // Featured Top Picks Slider
            _buildTopPickHero(context),
            const SizedBox(height: AppSpacing.lg),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.marginMobile),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 2. Horizontal Scrollable Category Toggles
                  _buildCategoryScrollRow(),
              const SizedBox(height: AppSpacing.sm),

              // 3. Dietary Filter Chips (Veg / Non-Veg)
              _buildDietaryFilterRow(),
              const SizedBox(height: AppSpacing.md),

              // 4. Food Bento Grid
              Text(
                _activeCategory == 'all'
                    ? 'Popular Near You'
                    : 'Explore Our ${_activeCategory[0].toUpperCase()}${_activeCategory.substring(1)}',
                style: AppTheme.headlineMd(context).copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              filteredDishes.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 48.0),
                        child: Column(
                          children: [
                            Icon(Icons.eco, size: 64, color: AppColors.secondary.withValues(alpha: 0.3)),
                            const SizedBox(height: 16),
                            const Text(
                              'No dishes found matching filters.',
                              style: TextStyle(color: AppColors.secondary, fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    )
                  : GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.72,
                      ),
                      itemCount: filteredDishes.length,
                      itemBuilder: (context, index) {
                        final dish = filteredDishes[index];
                        return _buildDishGridItem(context, dish);
                      },
                    ),
              const SizedBox(height: 32),
            ],
          ),
        ),
          ],
        ),
      ),
    );
  }

  Widget _buildYouMightLike(BuildContext context) {
    final user = AuthService.instance.currentUser;
    final userEmail = user?.email ?? '';
    final hasHistory = user != null &&
        OrderRepository.instance.getOrdersForUser(userEmail).isNotEmpty;
    final youMightLike = RecommendationEngine.instance
        .getYouMightLike(userEmail, 5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.marginMobile),
          child: Row(
            children: [
              Text(
                'You Might Like',
                style: AppTheme.headlineMd(context).copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (hasHistory) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primaryFixed,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.auto_awesome, size: 12, color: AppColors.primary),
                      SizedBox(width: 4),
                      Text(
                        'AI',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.marginMobile),
            itemCount: youMightLike.length,
            itemBuilder: (context, index) {
              final dish = youMightLike[index];
              final currentUser = AuthService.instance.currentUser;
              final showFavoriteOption = currentUser?.role == UserRole.user;
              final isFavorited = currentUser?.favorites.contains(dish['name']) ?? false;

              return Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: InkWell(
                  onTap: () => _openDishDetails(
                    dish['name'],
                    dish['price'],
                    dish['description'],
                    dish['imageUrl'],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: 140,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      image: DecorationImage(
                        image: AppImage.provider(dish['imageUrl']),
                        fit: BoxFit.cover,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x08000000),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        // Dark Gradient Overlay
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.1),
                                  Colors.black.withValues(alpha: 0.8),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Favorite Icon
                        if (showFavoriteOption)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: CircleAvatar(
                              radius: 12,
                              backgroundColor: Colors.white.withValues(alpha: 0.9),
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                iconSize: 14,
                                icon: Icon(
                                  isFavorited ? Icons.favorite : Icons.favorite_border,
                                  color: isFavorited ? Colors.red : AppColors.onSurface,
                                ),
                                onPressed: () {
                                  AuthService.instance.toggleFavorite(dish['name']);
                                },
                              ),
                            ),
                          ),
                        // Dish Info
                        Positioned(
                          bottom: 12,
                          left: 12,
                          right: 12,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dish['name'],
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '₹${dish['price'].toStringAsFixed(0)}',
                                style: const TextStyle(
                                  color: AppColors.primaryContainer,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTopPickHero(BuildContext context) {
    final user = AuthService.instance.currentUser;
    final userEmail = user?.email ?? '';
    final hasHistory = user != null &&
        OrderRepository.instance.getOrdersForUser(userEmail).isNotEmpty;
    final topPicks = RecommendationEngine.instance
        .getTopPicks(userEmail, 5);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.marginMobile),
          child: Row(
            children: [
              Text(
                hasHistory ? 'Your Top Picks' : 'Featured Top Picks',
                style: AppTheme.headlineMd(context).copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (hasHistory) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primaryFixed,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.auto_awesome, size: 12, color: AppColors.primary),
                      SizedBox(width: 4),
                      Text(
                        'AI',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 280,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.marginMobile),
            itemCount: topPicks.length,
            itemBuilder: (context, index) {
              final dish = topPicks[index];
              final currentUser = AuthService.instance.currentUser;
              final showFavoriteOption = currentUser?.role == UserRole.user;
              final isFavorited = currentUser?.favorites.contains(dish['name']) ?? false;

              return Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: InkWell(
                  onTap: () => _openDishDetails(
                    dish['name'],
                    dish['price'],
                    dish['description'],
                    dish['imageUrl'],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 260,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      image: DecorationImage(
                        image: AppImage.provider(dish['imageUrl']),
                        fit: BoxFit.cover,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0C000000),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        // Dark Gradient Overlay
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.3),
                                  Colors.black.withValues(alpha: 0.85),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Featured Badge
                        Positioned(
                          top: 12,
                          left: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              hasHistory ? 'FOR YOU' : 'FEATURED',
                              style: const TextStyle(
                                color: AppColors.onPrimary,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ),
                        ),
                        // Favorite Icon
                        if (showFavoriteOption)
                          Positioned(
                            top: 12,
                            right: 12,
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: Colors.white.withValues(alpha: 0.9),
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                iconSize: 18,
                                icon: Icon(
                                  isFavorited ? Icons.favorite : Icons.favorite_border,
                                  color: isFavorited ? Colors.red : AppColors.onSurface,
                                ),
                                onPressed: () {
                                  AuthService.instance.toggleFavorite(dish['name']);
                                },
                              ),
                            ),
                          ),
                        // Dish Info
                        Positioned(
                          bottom: 12,
                          left: 12,
                          right: 12,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dish['name'],
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.star, color: AppColors.primary, size: 14),
                                      const SizedBox(width: 4),
                                      Text(
                                        dish['rating'].toString(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '₹${dish['price'].toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: AppColors.primaryContainer,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryScrollRow() {
    final categories = ['all', 'burgers', 'pizza', 'salads'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: categories.map((cat) {
          final isSelected = _activeCategory == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: InkWell(
              onTap: () {
                setState(() {
                  _activeCategory = cat;
                });
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.outlineVariant.withValues(alpha: 0.5),
                  ),
                  boxShadow: isSelected
                      ? const [BoxShadow(color: Color(0x3DAB3500), blurRadius: 8, offset: Offset(0, 2))]
                      : null,
                ),
                child: Text(
                  cat[0].toUpperCase() + cat.substring(1),
                  style: TextStyle(
                    color: isSelected ? AppColors.onPrimary : AppColors.onSurface,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDietaryFilterRow() {
    return Row(
      children: [
        _buildDietChip('all', 'All Feed', null),
        const SizedBox(width: 8),
        _buildDietChip('veg', 'Veg', Colors.green),
        const SizedBox(width: 8),
        _buildDietChip('non-veg', 'Non-Veg', Colors.red),
      ],
    );
  }

  Widget _buildDietChip(String type, String label, Color? dotColor) {
    final isSelected = _dietaryFilter == type;
    return InkWell(
      onTap: () {
        setState(() {
          _dietaryFilter = type;
        });
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryFixed : AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.onPrimaryFixedVariant : AppColors.onSurface,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDishGridItem(BuildContext context, Map<String, dynamic> dish) {
    final currentUser = AuthService.instance.currentUser;
    final showFavoriteOption = currentUser?.role == UserRole.user;
    final isFavorited = currentUser?.favorites.contains(dish['name']) ?? false;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surfaceVariant),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image + Star rating
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    child: GestureDetector(
                      onTap: () => _openDishDetails(
                        dish['name'],
                        dish['price'],
                        dish['description'],
                        dish['imageUrl'],
                      ),
                      child: AppImage.widget(
                        dish['imageUrl'],
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                // Rating Badge
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.star, color: AppColors.primary, size: 12),
                        const SizedBox(width: 4),
                        Text(
                          dish['rating'].toString(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Dietary marker dot & Favorite Heart Button
                Positioned(
                  top: 8,
                  right: 8,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: dish['isVeg'] ? Colors.green : Colors.red, width: 1),
                        ),
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: dish['isVeg'] ? Colors.green : Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      if (showFavoriteOption) ...[
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () {
                            AuthService.instance.toggleFavorite(dish['name']);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.9),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isFavorited ? Icons.favorite : Icons.favorite_border,
                              color: isFavorited ? Colors.red : AppColors.secondary,
                              size: 14,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Info panel
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dish['name'],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '₹${dish['price'].toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.onSurface,
                      ),
                    ),
                    InkWell(
                      onTap: () => _openDishDetails(
                        dish['name'],
                        dish['price'],
                        dish['description'],
                        dish['imageUrl'],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- SEARCH SCREEN FLOW ---
  Widget _buildSearchScreen(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.marginMobile,
              vertical: AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Full-Width Search Input Bar
                Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.outlineVariant),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const Icon(Icons.search, color: AppColors.secondary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          style: const TextStyle(color: AppColors.onSurface),
                          decoration: const InputDecoration(
                            hintText: 'Search dishes, restaurants, or cuisines...',
                            hintStyle: TextStyle(color: AppColors.secondaryFixedDim),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // 2. Recent Searches Tags
                const Text(
                  'RECENT SEARCHES',
                  style: TextStyle(
                    color: AppColors.secondary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildRecentSearchChip('Spicy Tuna Roll'),
                    _buildRecentSearchChip('Vegan Burger'),
                    _buildRecentSearchChip('Margherita Pizza'),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // 3. Bento Categories Grid
                const Text(
                  'Categories',
                  style: TextStyle(
                    color: AppColors.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.33,
                  ),
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    return _buildBentoCategoryCard(context, cat['name']!, cat['imageUrl']!);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),

                // 4. Trending Now (Wide Card Style) — same data as admin
                Builder(
                  builder: (context) {
                    final allOrders = OrderRepository.instance.getAllOrders();
                    final allDishes = DishRepository.instance.getAllDishes();
                    final Map<String, int> dishOrderCounts = {};
                    for (final order in allOrders) {
                      for (final item in order.items) {
                        final dish = DishRepository.instance.getDish(item.dishId);
                        if (dish != null) {
                          dishOrderCounts[dish.name] = (dishOrderCounts[dish.name] ?? 0) + item.quantity;
                        }
                      }
                    }

                    List<Map<String, dynamic>> trendingItems;
                    if (dishOrderCounts.isEmpty) {
                      // Fallback: top-rated dishes
                      final sorted = List.from(allDishes)..sort((a, b) => b.rating.compareTo(a.rating));
                      trendingItems = sorted.take(5).map((d) => {
                        'name': d.name,
                        'price': d.price,
                        'rating': d.rating,
                        'imageUrl': d.imageUrl,
                        'description': d.description,
                      }).toList();
                    } else {
                      final sortedNames = dishOrderCounts.keys.toList()
                        ..sort((a, b) => dishOrderCounts[b]!.compareTo(dishOrderCounts[a]!));
                      trendingItems = sortedNames.take(5).map((name) {
                        final dish = allDishes.firstWhere((d) => d.name == name);
                        return {
                          'name': dish.name,
                          'price': dish.price,
                          'rating': dish.rating,
                          'imageUrl': dish.imageUrl,
                          'description': dish.description,
                        };
                      }).toList();
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Trending Now',
                          style: TextStyle(
                            color: AppColors.onSurface,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: trendingItems.length,
                          itemBuilder: (context, index) {
                            return _buildTrendingCard(context, trendingItems[index]);
                          },
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecentSearchChip(String tag) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.history, size: 16, color: AppColors.secondary),
          const SizedBox(width: 6),
          Text(
            tag,
            style: const TextStyle(
              color: AppColors.onSurface,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBentoCategoryCard(BuildContext context, String name, String imageUrl) {
    return InkWell(
      onTap: () {
        setState(() {
          _activeCategory = name.toLowerCase();
          // If we clicked from search, go to Home mode to view category
          if (!widget.isHomeOnly) {
            _dietaryFilter = 'all';
            // Trigger switching home category by passing parameter or updating internal state if they are single screen
            // Since we implemented it inside search_screen, we can just switch view state or route to /home
          }
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          image: DecorationImage(
            image: AppImage.provider(imageUrl),
            fit: BoxFit.cover,
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.2),
                      Colors.black.withValues(alpha: 0.75),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 12,
              left: 12,
              child: Text(
                name,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendingCard(BuildContext context, Map<String, dynamic> item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 15,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Glistening Food Image
            Container(
              height: 180,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                image: DecorationImage(
                  image: AppImage.provider(item['imageUrl']),
                  fit: BoxFit.cover,
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            item['rating'].toString(),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Info Row
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['name'],
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item['description'],
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '₹${item['price'].toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  FloatingActionButton(
                    onPressed: () => _openDishDetails(
                      item['name'],
                      item['price'],
                      item['description'],
                      item['imageUrl'],
                    ),
                    mini: true,
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    child: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
