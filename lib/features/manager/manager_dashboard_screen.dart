import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/auth_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/database/dish_repository.dart';
import '../../core/database/order_repository.dart';
import 'package:intl/intl.dart';

class ManagerDashboardScreen extends StatelessWidget {
  const ManagerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 1,
        title: Text(
          'Overview',
          style: AppTheme.headlineMd(context).copyWith(
            color: AppColors.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today, size: 14, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  DateFormat('MMM d, yyyy').format(DateTime.now()),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService.instance.logout();
              if (context.mounted) context.go('/login');
            },
            tooltip: 'Log Out',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.marginMobile),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Service metrics subtitle
              const Text(
                "Today's service metrics and kitchen status.",
                style: TextStyle(color: AppColors.secondary, fontSize: 14),
              ),
              const SizedBox(height: 20),

              // 2. Financial Summary Cards (Total Revenue, Expected Profit, Operational Costs)
              _buildFinancialSummaryRow(context),
              const SizedBox(height: AppSpacing.lg),

              // 3. Profit Margin Trend Bar Chart
              _buildProfitMarginChartCard(context),
              const SizedBox(height: AppSpacing.lg),

              // 4. Trending Dishes Bento Grid
              _buildTrendingDishesSection(context),
              const SizedBox(height: AppSpacing.lg),

              // 6. Inventory alerts
              _buildInventoryAlertsSection(context),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFinancialSummaryRow(BuildContext context) {
    final allOrders = OrderRepository.instance.getAllOrders();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    // Sum revenue for today and yesterday
    double todayRevenue = 0;
    double yesterdayRevenue = 0;
    for (final o in allOrders) {
      final d = DateTime(o.createdAt.year, o.createdAt.month, o.createdAt.day);
      if (d == today) todayRevenue += o.total;
      if (d == yesterday) yesterdayRevenue += o.total;
    }
    final double expectedProfit = todayRevenue * 0.6;

    // Calculate % change vs yesterday
    String revenueTrend;
    bool revenueTrendPositive = true;
    if (yesterdayRevenue == 0) {
      revenueTrend = 'No data from yesterday yet';
      revenueTrendPositive = false;
    } else {
      final pct = ((todayRevenue - yesterdayRevenue) / yesterdayRevenue * 100);
      revenueTrendPositive = pct >= 0;
      revenueTrend = '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}% vs yesterday';
    }

    String profitTrend;
    bool profitTrendPositive = true;
    if (yesterdayRevenue == 0) {
      profitTrend = 'No data from yesterday yet';
      profitTrendPositive = false;
    } else {
      final yesterdayProfit = yesterdayRevenue * 0.6;
      final pct = ((expectedProfit - yesterdayProfit) / yesterdayProfit * 100);
      profitTrendPositive = pct >= 0;
      profitTrend = '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}% vs yesterday';
    }

    return Column(
      children: [
        _buildFinancialCard(
          context,
          title: 'Total Revenue',
          value: '₹${todayRevenue.toStringAsFixed(0)}',
          trend: revenueTrend,
          isTrendPositive: revenueTrendPositive,
          icon: Icons.payments,
          iconColor: AppColors.primary,
          bgColor: AppColors.primaryFixed,
        ),
        const SizedBox(height: 12),
        _buildFinancialCard(
          context,
          title: 'Expected Profit',
          value: '₹${expectedProfit.toStringAsFixed(0)}',
          trend: profitTrend,
          isTrendPositive: profitTrendPositive,
          icon: Icons.account_balance_wallet,
          iconColor: AppColors.secondary,
          bgColor: AppColors.surfaceContainerHigh,
        ),
      ],
    );
  }

  Widget _buildFinancialCard(
    BuildContext context, {
    required String title,
    required String value,
    required String trend,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    bool isTrendPositive = true,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: AppTheme.headlineMd(context).copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 32,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      isTrendPositive ? Icons.trending_up : Icons.trending_down,
                      size: 14,
                      color: isTrendPositive ? AppColors.primary : AppColors.secondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      trend,
                      style: TextStyle(
                        fontSize: 11,
                        color: isTrendPositive ? AppColors.primary : AppColors.secondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: bgColor.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfitMarginChartCard(BuildContext context) {
    // Build last-7-days bar chart from real order data
    final allOrders = OrderRepository.instance.getAllOrders();
    final now = DateTime.now();
    final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    // Map each of last 7 days to its total revenue
    final Map<String, double> dailyRevenue = {};
    final List<String> last7Labels = [];
    final List<DateTime> last7Dates = [];
    for (int i = 6; i >= 0; i--) {
      final date = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      final label = dayNames[date.weekday - 1];
      last7Labels.add(label);
      last7Dates.add(date);
      dailyRevenue[date.toIso8601String().substring(0, 10)] = 0;
    }
    for (final o in allOrders) {
      final key = o.createdAt.toIso8601String().substring(0, 10);
      if (dailyRevenue.containsKey(key)) {
        dailyRevenue[key] = dailyRevenue[key]! + o.total;
      }
    }
    final revenueValues = last7Dates
        .map((d) => dailyRevenue[d.toIso8601String().substring(0, 10)] ?? 0.0)
        .toList();
    final double maxRevenue = revenueValues.reduce((a, b) => a > b ? a : b);

    final List<Map<String, dynamic>> barData = [];
    for (int i = 0; i < 7; i++) {
      final isActive = i == 6; // today is last
      final heightPercent = maxRevenue > 0 ? (revenueValues[i] / maxRevenue) : 0.0;
      barData.add({
        'day': last7Labels[i],
        'val': heightPercent,
        'isActive': isActive,
        'revenue': revenueValues[i],
      });
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Profit Margin Trend',
                style: AppTheme.headlineMd(context).copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {},
                child: const Text('View Report'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Bar Chart — real revenue data
          SizedBox(
            height: 220,
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: barData.map((data) {
                      final double heightPercent = (data['val'] as double).clamp(0.0, 1.0);
                      final bool isActive = data['isActive'];
                      final double rev = data['revenue'];
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (rev > 0)
                            Text(
                              '₹${rev.toStringAsFixed(0)}',
                              style: TextStyle(
                                color: isActive ? AppColors.primary : AppColors.secondary,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Container(
                            width: 28,
                            height: heightPercent > 0 ? (140 * heightPercent).clamp(4.0, 140.0) : 4.0,
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.primary
                                  : (rev > 0
                                      ? AppColors.primary.withValues(alpha: 0.3)
                                      : AppColors.surfaceContainerHighest),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                              boxShadow: isActive
                                  ? [
                                      BoxShadow(
                                        color: AppColors.primary.withValues(alpha: 0.3),
                                        blurRadius: 8,
                                        offset: const Offset(0, -2),
                                      )
                                    ]
                                  : null,
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: barData.map((data) {
                    final bool isActive = data['isActive'];
                    return Text(
                      data['day'],
                      style: TextStyle(
                        color: isActive ? AppColors.primary : AppColors.secondary,
                        fontSize: 11,
                        fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendingDishesSection(BuildContext context) {
    // Dynamically calculate dish frequencies from order history
    final allOrders = OrderRepository.instance.getAllOrders();
    final Map<String, int> dishOrderCounts = {};
    for (final order in allOrders) {
      for (final item in order.items) {
        final dish = DishRepository.instance.getDish(item.dishId);
        if (dish != null) {
          dishOrderCounts[dish.name] = (dishOrderCounts[dish.name] ?? 0) + item.quantity;
        }
      }
    }

    final dishesList = DishRepository.instance.getAllDishes();
    final List<Map<String, dynamic>> trendItems = [];

    if (dishOrderCounts.isEmpty) {
      // Fallback if no orders are placed yet (using rating)
      final sortedDishes = List<dynamic>.from(dishesList)
        ..sort((a, b) => b.rating.compareTo(a.rating));
      for (var i = 0; i < sortedDishes.length && i < 3; i++) {
        final d = sortedDishes[i];
        trendItems.add({
          'name': d.name,
          'orders': '0 Orders',
          'icon': Icons.trending_up,
          'iconColor': AppColors.secondary,
          'imageUrl': d.imageUrl,
        });
      }
    } else {
      // Sort dishes by number of orders
      final sortedDishNames = dishOrderCounts.keys.toList()
        ..sort((a, b) => dishOrderCounts[b]!.compareTo(dishOrderCounts[a]!));

      for (var i = 0; i < sortedDishNames.length && i < 5; i++) {
        final name = sortedDishNames[i];
        final count = dishOrderCounts[name]!;
        final dish = dishesList.firstWhere((d) => d.name == name);
        trendItems.add({
          'name': name,
          'orders': '$count Order${count == 1 ? "" : "s"}',
          'icon': i == 0 ? Icons.local_fire_department : Icons.trending_up,
          'iconColor': i == 0 ? AppColors.primary : AppColors.secondary,
          'imageUrl': dish.imageUrl,
        });
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Trending Dishes',
                style: AppTheme.headlineMd(context).copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Live Updates',
                  style: TextStyle(
                    color: AppColors.secondary,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Horizontal list of trending dishes
          SizedBox(
            height: 190,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: trendItems.length,
              itemBuilder: (context, index) {
                final item = trendItems[index];
                return Container(
                  width: 140,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 90,
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                          image: DecorationImage(
                            image: NetworkImage(item['imageUrl']),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['name'],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  item['orders'],
                                  style: const TextStyle(color: AppColors.secondary, fontSize: 10),
                                ),
                                Icon(item['icon'], color: item['iconColor'], size: 14),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryAlertsSection(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Inventory Alerts',
            style: AppTheme.headlineMd(context).copyWith(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          // Critical
          _buildInventoryAlertCard(
            title: 'Truffle Oil Depleted',
            desc: 'Station 2 is completely out. Impacts 3 active menu items.',
            status: 'Reorder Now',
            icon: Icons.warning,
            statusColor: AppColors.error,
            bgColor: AppColors.errorContainer.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 12),
          // Warning
          _buildInventoryAlertCard(
            title: 'Low Stock: Avocados',
            desc: 'Only 15 units remaining. Estimated run-out in 2 hours.',
            status: 'Notify Kitchen',
            icon: Icons.error,
            statusColor: AppColors.primary,
            bgColor: AppColors.primaryFixed.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 12),
          // Info
          _buildInventoryAlertCard(
            title: 'Morning Delivery Received',
            desc: 'Fresh produce order logged at 06:30 AM.',
            status: '',
            icon: Icons.inventory_2,
            statusColor: AppColors.secondary,
            bgColor: AppColors.surfaceContainerHigh,
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryAlertCard({
    required String title,
    required String desc,
    required String status,
    required IconData icon,
    required Color statusColor,
    required Color bgColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 4,
            child: Container(color: statusColor),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: statusColor, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        desc,
                        style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 11),
                      ),
                      if (status.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: () {},
                          child: Text(
                            status,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              decoration: TextDecoration.underline,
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
        ],
      ),
    );
  }
}
