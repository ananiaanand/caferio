import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'dart:math';

import '../../core/auth/auth_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/database/dish_repository.dart';
import '../../core/database/order_repository.dart';
import '../../core/models/order.dart';
import '../../core/database/prediction_repository.dart';

class FinancialAnalyticsScreen extends StatefulWidget {
  const FinancialAnalyticsScreen({super.key});

  @override
  State<FinancialAnalyticsScreen> createState() => _FinancialAnalyticsScreenState();
}

class _FinancialAnalyticsScreenState extends State<FinancialAnalyticsScreen> {
  late DateTime selectedMonth1;
  late DateTime selectedMonth2;

  // ── ML Prediction state ───────────────────────────────────────────────────
  PredictionResult? _prediction;
  TrainResult? _trainResult;
  int? _mlUserId;
  bool _mlLoading = false;
  bool _mlError = false;
  bool _retraining = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    selectedMonth1 = DateTime(now.year, now.month);
    selectedMonth2 = DateTime(now.year, now.month - 1);
    _loadPrediction();
  }

  Future<void> _loadPrediction() async {
    setState(() { _mlLoading = true; _mlError = false; });
    try {
      final email = AuthService.instance.currentUser?.email ?? 'caferioadmin@gmail.com';
      final uid = await PredictionRepository.instance.getUserId(email);
      if (uid == null) { setState(() { _mlError = true; _mlLoading = false; }); return; }
      _mlUserId = uid;
      final pred = await PredictionRepository.instance.predictNextDay(uid);
      if (mounted) setState(() { _prediction = pred; _mlLoading = false; });
    } catch (_) {
      if (mounted) setState(() { _mlError = true; _mlLoading = false; });
    }
  }

  Future<void> _retrain() async {
    if (_mlUserId == null) return;
    setState(() { _retraining = true; });
    final result = await PredictionRepository.instance.trainModel(_mlUserId!);
    if (mounted) setState(() { _retraining = false; _trainResult = result; });
    if (result != null) await _loadPrediction();
  }

  List<Order> _getOrdersForMonth(DateTime monthYear) {
    return OrderRepository.instance.getAllOrders().where((o) {
      return o.createdAt.year == monthYear.year && o.createdAt.month == monthYear.month;
    }).toList();
  }

  List<double> _getDailyRevenueForMonth(DateTime monthYear) {
    final orders = _getOrdersForMonth(monthYear);
    // Assuming 31 days max for rendering simplicity across the X-axis mapping
    final daysInMonth = DateTime(monthYear.year, monthYear.month + 1, 0).day;
    final List<double> dailyRevenues = List.filled(daysInMonth, 0.0);
    for (final order in orders) {
      if (order.createdAt.day >= 1 && order.createdAt.day <= daysInMonth) {
        dailyRevenues[order.createdAt.day - 1] += order.total;
      }
    }
    return dailyRevenues;
  }

  void _selectMonth1() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedMonth1,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null) {
      setState(() {
        selectedMonth1 = DateTime(date.year, date.month);
      });
    }
  }

  void _selectMonth2() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedMonth2,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null) {
      setState(() {
        selectedMonth2 = DateTime(date.year, date.month);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 1,
        title: Text(
          'Financial Analytics',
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
              const Text(
                'Detailed profit margins and financial performance.',
                style: TextStyle(color: AppColors.secondary, fontSize: 14),
              ),
              const SizedBox(height: 20),

              _buildBentoSummaryRow(),
              const SizedBox(height: AppSpacing.lg),

              _buildMlPredictionCard(context),
              const SizedBox(height: AppSpacing.lg),

              _buildRevenueCostChartCard(context),
              const SizedBox(height: AppSpacing.lg),

              _buildProfitByCategoryCard(context),
              const SizedBox(height: AppSpacing.lg),

              _buildTopDriversCard(context),
              const SizedBox(height: AppSpacing.lg),

              _buildInventoryAlertsSection(context),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBentoSummaryRow() {
    final ordersMonth = _getOrdersForMonth(selectedMonth1);
    final double totalRevenue = ordersMonth.fold(0.0, (sum, order) => sum + order.total);
    final double netProfit = totalRevenue * 0.6; // Assuming 60% profit margin overall

    final ordersMonthLast = _getOrdersForMonth(selectedMonth2);
    final double totalRevenueLast = ordersMonthLast.fold(0.0, (sum, order) => sum + order.total);
    final double netProfitLast = totalRevenueLast * 0.6;

    final revDiff = totalRevenueLast == 0 ? 100.0 : ((totalRevenue - totalRevenueLast) / totalRevenueLast * 100);
    final profDiff = netProfitLast == 0 ? 100.0 : ((netProfit - netProfitLast) / netProfitLast * 100);

    return Column(
      children: [
        _buildBentoCard(
          title: 'Net Profit',
          value: '₹${netProfit.toStringAsFixed(0)}',
          trend: '${profDiff >= 0 ? '+' : ''}${profDiff.toStringAsFixed(1)}% vs ${DateFormat('MMM').format(selectedMonth2)}',
          icon: Icons.account_balance,
          iconColor: AppColors.primary,
          bgColor: AppColors.primaryFixed,
          isTrendPositive: profDiff >= 0,
        ),
        const SizedBox(height: 12),
        _buildBentoCard(
          title: 'Total Revenue',
          value: '₹${totalRevenue.toStringAsFixed(0)}',
          trend: '${revDiff >= 0 ? '+' : ''}${revDiff.toStringAsFixed(1)}% vs ${DateFormat('MMM').format(selectedMonth2)}',
          icon: Icons.payments,
          iconColor: AppColors.primary,
          bgColor: AppColors.primaryFixed,
          isTrendPositive: revDiff >= 0,
        ),
      ],
    );
  }

  // ── ML Prediction Card ────────────────────────────────────────────────────
  Widget _buildMlPredictionCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E), Color(0xFF0F3460)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.auto_graph, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ML Profit Predictor',
                      style: AppTheme.headlineMd(context).copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    const Text(
                      'Gradient Boosting + Random Forest Ensemble',
                      style: TextStyle(color: Color(0xFF8899AA), fontSize: 11),
                    ),
                  ],
                ),
              ),
              // Retrain button
              _retraining
                  ? const SizedBox(
                      width: 22, height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                    )
                  : TextButton.icon(
                      onPressed: _retrain,
                      icon: const Icon(Icons.model_training, size: 15, color: AppColors.primary),
                      label: const Text('Retrain', style: TextStyle(color: AppColors.primary, fontSize: 12)),
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                    ),
            ],
          ),
          const SizedBox(height: 24),

          // Body
          if (_mlLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          else if (_mlError || _prediction == null)
            Center(
              child: Column(
                children: [
                  const Icon(Icons.cloud_off, color: Color(0xFF8899AA), size: 40),
                  const SizedBox(height: 12),
                  const Text(
                    'ML server unavailable',
                    style: TextStyle(color: Color(0xFF8899AA), fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Run: python api.py',
                    style: TextStyle(color: Color(0xFF556677), fontSize: 11, fontFamily: 'monospace'),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _loadPrediction,
                    icon: const Icon(Icons.refresh, size: 16, color: AppColors.primary),
                    label: const Text('Retry', style: TextStyle(color: AppColors.primary)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                ],
              ),
            )
          else
            _buildPredictionBody(context),

          // Retrain result banner
          if (_trainResult != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.primary, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Model retrained on ${_trainResult!.nSamples} samples — '
                      'R² ${_trainResult!.r2.toStringAsFixed(3)}, '
                      'MAE ₹${_trainResult!.mae.toStringAsFixed(0)}',
                      style: const TextStyle(color: AppColors.primary, fontSize: 11),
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

  Widget _buildPredictionBody(BuildContext context) {
    final p = _prediction!;
    final fmt = NumberFormat('₹#,##0', 'en_IN');
    final ciLow  = p.confidenceInterval.isNotEmpty ? p.confidenceInterval[0] : 0.0;
    final ciHigh = p.confidenceInterval.length > 1  ? p.confidenceInterval[1] : 0.0;
    final isUp = p.predictedProfit >= p.lastActualProfit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Main prediction number
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tomorrow\'s Predicted Profit',
                      style: TextStyle(color: Color(0xFF8899AA), fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(
                    fmt.format(p.predictedProfit),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Range: ${fmt.format(ciLow)} – ${fmt.format(ciHigh)}',
                    style: const TextStyle(color: Color(0xFF556677), fontSize: 11),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: (isUp ? Colors.green : Colors.red).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: (isUp ? Colors.green : Colors.red).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isUp ? Icons.trending_up : Icons.trending_down,
                        color: isUp ? Colors.greenAccent : Colors.redAccent,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${isUp ? '+' : ''}${((p.predictedProfit - p.lastActualProfit) / (p.lastActualProfit + 1) * 100).toStringAsFixed(1)}%',
                        style: TextStyle(
                          color: isUp ? Colors.greenAccent : Colors.redAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'For ${p.predictionFor}',
                  style: const TextStyle(color: Color(0xFF556677), fontSize: 10),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        // Divider
        Container(
          height: 1,
          color: Colors.white.withValues(alpha: 0.08),
        ),
        const SizedBox(height: 16),
        // Stats row
        Row(
          children: [
            _buildMlStat('Last Revenue', fmt.format(p.lastActualRevenue)),
            _buildMlStat('Last Profit', fmt.format(p.lastActualProfit)),
            _buildMlStat('Model', p.modelVersion),
          ],
        ),
      ],
    );
  }

  Widget _buildMlStat(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF556677), fontSize: 10)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBentoCard({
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
                    fontSize: 14,
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: AppTheme.headlineLg(context).copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      isTrendPositive ? Icons.trending_up : Icons.trending_down,
                      color: isTrendPositive ? AppColors.primary : AppColors.error,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      trend,
                      style: TextStyle(
                        fontSize: 12,
                        color: isTrendPositive ? AppColors.primary : AppColors.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: bgColor,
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

  Widget _buildRevenueCostChartCard(BuildContext context) {
    final m1Data = _getDailyRevenueForMonth(selectedMonth1);
    final m2Data = _getDailyRevenueForMonth(selectedMonth2);
    final m1Label = DateFormat('MMM yyyy').format(selectedMonth1);
    final m2Label = DateFormat('MMM yyyy').format(selectedMonth2);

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
                'Revenue Comparison',
                style: AppTheme.headlineMd(context).copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              OutlinedButton.icon(
                onPressed: _selectMonth1,
                icon: const Icon(Icons.calendar_month, size: 16, color: AppColors.primary),
                label: Text(m1Label, style: const TextStyle(color: AppColors.primary)),
              ),
              const Text('vs'),
              OutlinedButton.icon(
                onPressed: _selectMonth2,
                icon: const Icon(Icons.calendar_month, size: 16, color: AppColors.secondary),
                label: Text(m2Label, style: const TextStyle(color: AppColors.secondary)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(m1Label, style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
              const SizedBox(width: 16),
              Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(color: AppColors.secondary, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(m2Label, style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
            ],
          ),
          const SizedBox(height: 24),
          // Chart drawing simulation using standard CustomPaint or drawing widget
          SizedBox(
            height: 180,
            child: CustomPaint(
              painter: ChartLinePainter(month1Data: m1Data, month2Data: m2Data),
            ),
          ),
          const SizedBox(height: 12),
          // X Axis labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('1st', style: TextStyle(fontSize: 11, color: AppColors.secondary)),
              Text('10th', style: TextStyle(fontSize: 11, color: AppColors.secondary)),
              Text('20th', style: TextStyle(fontSize: 11, color: AppColors.secondary)),
              Text('30th', style: TextStyle(fontSize: 11, color: AppColors.secondary)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfitByCategoryCard(BuildContext context) {
    final categories = [
      {'name': 'Mains / Entrees', 'value': '₹15,400', 'margin': '44% margin', 'prog': 0.85},
      {'name': 'Drinks / Bar', 'value': '₹10,150', 'margin': '78% margin', 'prog': 0.65},
      {'name': 'Appetizers', 'value': '₹6,250', 'margin': '52% margin', 'prog': 0.40},
      {'name': 'Desserts', 'value': '₹3,000', 'margin': '65% margin', 'prog': 0.25},
    ];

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
            'Profit by Category',
            style: AppTheme.headlineMd(context).copyWith(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          ...categories.map((cat) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        cat['name'] as String,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.onSurface,
                        ),
                      ),
                      Text(
                        cat['value'] as String,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: cat['prog'] as double,
                      backgroundColor: AppColors.surfaceContainerHigh,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    cat['margin'] as String,
                    style: const TextStyle(color: AppColors.secondary, fontSize: 11),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTopDriversCard(BuildContext context) {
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
    final List<Map<String, String>> items = [];

    if (dishOrderCounts.isEmpty) {
      final sortedDishes = List<dynamic>.from(dishesList)
        ..sort((a, b) => b.rating.compareTo(a.rating));
      for (var i = 0; i < sortedDishes.length && i < 2; i++) {
        final d = sortedDishes[i];
        final cost = d.price * 0.4;
        final margin = ((d.price - cost) / d.price * 100).toStringAsFixed(1);
        items.add({
          'name': d.name,
          'vol': '0',
          'cost': '₹${cost.toStringAsFixed(0)}',
          'sell': '₹${d.price.toStringAsFixed(0)}',
          'margin': '$margin%',
          'imageUrl': d.imageUrl,
        });
      }
    } else {
      final sortedDishNames = dishOrderCounts.keys.toList()
        ..sort((a, b) => dishOrderCounts[b]!.compareTo(dishOrderCounts[a]!));

      for (var i = 0; i < sortedDishNames.length && i < 2; i++) {
        final name = sortedDishNames[i];
        final count = dishOrderCounts[name]!;
        final dish = dishesList.firstWhere((d) => d.name == name);
        final cost = dish.price * 0.4;
        final margin = ((dish.price - cost) / dish.price * 100).toStringAsFixed(1);
        items.add({
          'name': name,
          'vol': count.toString(),
          'cost': '₹${cost.toStringAsFixed(0)}',
          'sell': '₹${dish.price.toStringAsFixed(0)}',
          'margin': '$margin%',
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
                'Top Profit Drivers',
                style: AppTheme.headlineMd(context).copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {},
                child: const Text('Full Report'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: AppColors.outlineVariant),
          const SizedBox(height: 12),
          ...items.map((item) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      image: DecorationImage(
                        image: NetworkImage(item['imageUrl']!),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['name']!,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Vol: ${item['vol']!} | Cost: ${item['cost']!} | Sell: ${item['sell']!}',
                          style: const TextStyle(color: AppColors.secondary, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.arrow_upward, size: 12, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(
                          item['margin']!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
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

class ChartLinePainter extends CustomPainter {
  final List<double> month1Data;
  final List<double> month2Data;

  ChartLinePainter({required this.month1Data, required this.month2Data});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint revPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final Paint costPaint = Paint()
      ..color = AppColors.secondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final double w = size.width;
    final double h = size.height;

    double maxVal = 100.0; // minimum scale
    for (final v in month1Data) { maxVal = max(maxVal, v); }
    for (final v in month2Data) { maxVal = max(maxVal, v); }
    // Add some padding to the max value
    maxVal *= 1.2;

    Path buildPath(List<double> data) {
      final path = Path();
      if (data.isEmpty) return path;
      final stepX = w / (data.length - 1);
      
      path.moveTo(0, h - (data[0] / maxVal * h));
      for (int i = 1; i < data.length; i++) {
        path.lineTo(i * stepX, h - (data[i] / maxVal * h));
      }
      return path;
    }

    final revPath = buildPath(month1Data);
    final costPath = buildPath(month2Data);

    canvas.drawPath(costPath, costPaint);
    canvas.drawPath(revPath, revPaint);

    if (month1Data.isNotEmpty) {
      final lastPointX = w;
      final lastPointY = h - (month1Data.last / maxVal * h);
      final Paint dotPaint = Paint()..color = AppColors.primary;
      canvas.drawCircle(Offset(lastPointX, lastPointY), 5, dotPaint);

      final Paint borderPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(lastPointX, lastPointY), 3, borderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant ChartLinePainter oldDelegate) {
    return oldDelegate.month1Data != month1Data || oldDelegate.month2Data != month2Data;
  }
}
