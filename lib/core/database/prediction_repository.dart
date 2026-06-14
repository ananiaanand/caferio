import 'dart:convert';
import 'package:http/http.dart' as http;

/// Connects to the Python Flask ML API running on port 5000.
class PredictionRepository {
  PredictionRepository._();
  static final PredictionRepository instance = PredictionRepository._();

  static const String _baseUrl = 'http://localhost:5000/api';

  // ── Fetch user ID by email ─────────────────────────────────────────────────
  Future<int?> getUserId(String email) async {
    try {
      final uri = Uri.parse('$_baseUrl/users/by-email/$email');
      final response = await http.get(uri).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        return body['data']['id'] as int?;
      }
    } catch (_) {}
    return null;
  }

  // ── Predict next day profit/revenue ───────────────────────────────────────
  Future<PredictionResult?> predictNextDay(int userId) async {
    try {
      final uri = Uri.parse('$_baseUrl/users/$userId/predict');
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final data = body['data'];
        return PredictionResult.fromJson(data);
      }
    } catch (_) {}
    return null;
  }

  // ── Fetch summary history ─────────────────────────────────────────────────
  Future<List<DailySummary>> getSummaryHistory(int userId, {int limit = 30}) async {
    try {
      final uri = Uri.parse('$_baseUrl/users/$userId/history?limit=$limit');
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final List<dynamic> data = body['data'];
        return data.map((d) => DailySummary.fromJson(d)).toList();
      }
    } catch (_) {}
    return [];
  }

  // ── Trigger model retraining ───────────────────────────────────────────────
  Future<TrainResult?> trainModel(int userId) async {
    try {
      final uri = Uri.parse('$_baseUrl/users/$userId/train');
      final response = await http
          .post(uri, headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 60));
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        return TrainResult.fromJson(body['data']);
      }
    } catch (_) {}
    return null;
  }

  // ── Feature importance ────────────────────────────────────────────────────
  Future<List<FeatureImportance>> getFeatureImportance(int userId) async {
    try {
      final uri = Uri.parse('$_baseUrl/users/$userId/feature-importance');
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final List<dynamic> data = body['data'];
        return data.map((d) => FeatureImportance.fromJson(d)).toList();
      }
    } catch (_) {}
    return [];
  }
}

// ─── Data Models ──────────────────────────────────────────────────────────────

class PredictionResult {
  final String predictionFor;
  final double predictedProfit;
  final List<double> confidenceInterval;
  final double lastActualProfit;
  final double lastActualRevenue;
  final String modelVersion;

  const PredictionResult({
    required this.predictionFor,
    required this.predictedProfit,
    required this.confidenceInterval,
    required this.lastActualProfit,
    required this.lastActualRevenue,
    required this.modelVersion,
  });

  factory PredictionResult.fromJson(Map<String, dynamic> json) {
    final ci = (json['confidence_interval'] as List<dynamic>)
        .map((v) => (v as num).toDouble())
        .toList();
    return PredictionResult(
      predictionFor: json['prediction_for'] as String? ?? '',
      predictedProfit: (json['predicted_profit'] as num?)?.toDouble() ?? 0.0,
      confidenceInterval: ci,
      lastActualProfit: (json['last_actual_profit'] as num?)?.toDouble() ?? 0.0,
      lastActualRevenue: (json['last_actual_revenue'] as num?)?.toDouble() ?? 0.0,
      modelVersion: json['model_version'] as String? ?? '',
    );
  }
}

class DailySummary {
  final String summaryDate;
  final double totalRevenue;
  final double totalProfit;
  final int ordersCount;
  final double? predictedProfit;

  const DailySummary({
    required this.summaryDate,
    required this.totalRevenue,
    required this.totalProfit,
    required this.ordersCount,
    this.predictedProfit,
  });

  factory DailySummary.fromJson(Map<String, dynamic> json) {
    return DailySummary(
      summaryDate: json['summary_date'] as String? ?? '',
      totalRevenue: (json['total_revenue'] as num?)?.toDouble() ?? 0.0,
      totalProfit: (json['total_profit'] as num?)?.toDouble() ?? 0.0,
      ordersCount: (json['orders_count'] as num?)?.toInt() ?? 0,
      predictedProfit: (json['predicted_profit'] as num?)?.toDouble(),
    );
  }
}

class TrainResult {
  final int nSamples;
  final double mae;
  final double rmse;
  final double r2;
  final String modelVersion;

  const TrainResult({
    required this.nSamples,
    required this.mae,
    required this.rmse,
    required this.r2,
    required this.modelVersion,
  });

  factory TrainResult.fromJson(Map<String, dynamic> json) {
    return TrainResult(
      nSamples: (json['n_samples'] as num?)?.toInt() ?? 0,
      mae: (json['mae'] as num?)?.toDouble() ?? 0.0,
      rmse: (json['rmse'] as num?)?.toDouble() ?? 0.0,
      r2: (json['r2'] as num?)?.toDouble() ?? 0.0,
      modelVersion: json['model_version'] as String? ?? '',
    );
  }
}

class FeatureImportance {
  final String feature;
  final double importance;
  const FeatureImportance({required this.feature, required this.importance});
  factory FeatureImportance.fromJson(Map<String, dynamic> json) {
    return FeatureImportance(
      feature: json['feature'] as String? ?? '',
      importance: (json['importance'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
