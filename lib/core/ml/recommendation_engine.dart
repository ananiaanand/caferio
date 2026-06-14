import 'dart:math';
import '../models/dish.dart';
import '../database/dish_repository.dart';
import '../database/order_repository.dart';

/// On-device ML-style recommendation engine.
///
/// Uses two classic techniques:
/// 1. **Top Picks** — frequency-based user profiling from order history
/// 2. **You Might Like** — content-based similarity via TF-IDF on dish
///    descriptions plus category/dietary/price signals.
class RecommendationEngine {
  RecommendationEngine._();
  static final RecommendationEngine instance = RecommendationEngine._();

  // ──────────────────────────────────────────────────────────────────────────
  // Public API
  // ──────────────────────────────────────────────────────────────────────────

  /// Returns the top [count] dishes personalised for [email].
  /// Falls back to highest-rated dishes for new users.
  List<Map<String, dynamic>> getTopPicks(String email, int count) {
    final allDishes = DishRepository.instance.getAllDishes();
    if (allDishes.isEmpty) return [];

    final profile = _buildUserProfile(email);

    // New user → return highest rated dishes
    if (profile.totalOrders == 0) {
      final sorted = List<Dish>.from(allDishes)
        ..sort((a, b) => b.rating.compareTo(a.rating));
      return sorted.take(count).map(_dishToMap).toList();
    }

    // Score every dish
    final scored = <_ScoredDish>[];
    for (final dish in allDishes) {
      final freq = _normalise(
        profile.dishFrequency[dish.id] ?? 0,
        profile.maxDishFrequency,
      );
      final catAffinity = profile.categoryWeight[dish.category] ?? 0.0;
      final dietMatch = (dish.isVeg == profile.prefersVeg) ? 1.0 : 0.0;
      final ratingNorm = dish.rating / 5.0;

      final score =
          freq * 0.40 +
          catAffinity * 0.30 +
          dietMatch * 0.20 +
          ratingNorm * 0.10;

      scored.add(_ScoredDish(dish, score));
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.take(count).map((s) => _dishToMap(s.dish)).toList();
  }

  /// Returns [count] dishes similar to the user's ordered/favourited items
  /// that the user has **not yet tried**, enabling discovery.
  List<Map<String, dynamic>> getYouMightLike(String email, int count) {
    final allDishes = DishRepository.instance.getAllDishes();
    if (allDishes.isEmpty) return [];

    final profile = _buildUserProfile(email);

    // New user → return a diverse mix across categories
    if (profile.totalOrders == 0) {
      return _diverseFallback(allDishes, count);
    }

    // Build TF-IDF corpus once
    final tfidf = _computeTfIdf(allDishes);

    // Identify dishes the user has ordered
    final orderedIds = profile.dishFrequency.keys.toSet();

    // For each un-ordered dish, compute its max similarity to any ordered dish
    final candidates = <_ScoredDish>[];
    for (final dish in allDishes) {
      if (orderedIds.contains(dish.id)) continue; // skip already-ordered

      double bestSimilarity = 0;
      for (final orderedId in orderedIds) {
        final orderedDish = DishRepository.instance.getDish(orderedId);
        if (orderedDish == null) continue;
        final sim = _dishSimilarity(dish, orderedDish, tfidf);
        if (sim > bestSimilarity) bestSimilarity = sim;
      }

      candidates.add(_ScoredDish(dish, bestSimilarity));
    }

    candidates.sort((a, b) => b.score.compareTo(a.score));
    return candidates.take(count).map((s) => _dishToMap(s.dish)).toList();
  }

  // ──────────────────────────────────────────────────────────────────────────
  // User Profile Builder
  // ──────────────────────────────────────────────────────────────────────────

  _UserProfile _buildUserProfile(String email) {
    final orders = OrderRepository.instance.getOrdersForUser(email);

    final dishFreq = <String, int>{};
    final catCount = <String, int>{};
    int vegCount = 0;
    int nonVegCount = 0;
    int totalItems = 0;

    for (final order in orders) {
      for (final item in order.items) {
        final dish = DishRepository.instance.getDish(item.dishId);
        if (dish == null) continue;

        final qty = item.quantity;
        dishFreq[dish.id] = (dishFreq[dish.id] ?? 0) + qty;
        catCount[dish.category] = (catCount[dish.category] ?? 0) + qty;
        if (dish.isVeg) {
          vegCount += qty;
        } else {
          nonVegCount += qty;
        }
        totalItems += qty;
      }
    }

    // Normalise category weights to [0, 1]
    final catWeight = <String, double>{};
    if (totalItems > 0) {
      for (final entry in catCount.entries) {
        catWeight[entry.key] = entry.value / totalItems;
      }
    }

    final maxFreq = dishFreq.values.fold<int>(0, max);

    return _UserProfile(
      dishFrequency: dishFreq,
      categoryWeight: catWeight,
      prefersVeg: vegCount >= nonVegCount,
      totalOrders: orders.length,
      maxDishFrequency: maxFreq,
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // TF-IDF Implementation
  // ──────────────────────────────────────────────────────────────────────────

  /// Computes TF-IDF vectors for all dish descriptions.
  /// Returns a map: dishId → { term → tfidf weight }.
  Map<String, Map<String, double>> _computeTfIdf(List<Dish> dishes) {
    final stopWords = {
      'a', 'an', 'the', 'and', 'or', 'in', 'on', 'of', 'with', 'for',
      'our', 'is', 'are', 'was', 'to', 'it', 'at', 'by', 'from',
    };

    // Step 1: Tokenise each dish description
    final docs = <String, List<String>>{};
    for (final dish in dishes) {
      final tokens = dish.description
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
          .split(RegExp(r'\s+'))
          .where((t) => t.length > 2 && !stopWords.contains(t))
          .toList();
      // Also inject category and dietary tags as synthetic tokens
      tokens.add(dish.category);
      tokens.add(dish.isVeg ? 'vegetarian' : 'nonvegetarian');
      docs[dish.id] = tokens;
    }

    // Step 2: Compute document frequency (DF) for each term
    final df = <String, int>{};
    for (final tokens in docs.values) {
      final unique = tokens.toSet();
      for (final term in unique) {
        df[term] = (df[term] ?? 0) + 1;
      }
    }

    final n = docs.length;

    // Step 3: Compute TF-IDF for each document
    final tfidf = <String, Map<String, double>>{};
    for (final entry in docs.entries) {
      final tf = <String, int>{};
      for (final token in entry.value) {
        tf[token] = (tf[token] ?? 0) + 1;
      }

      final vec = <String, double>{};
      final maxTf = tf.values.fold<int>(0, max);
      for (final termEntry in tf.entries) {
        final normalTf = termEntry.value / (maxTf == 0 ? 1 : maxTf);
        final idf = log((n + 1) / ((df[termEntry.key] ?? 0) + 1)) + 1;
        vec[termEntry.key] = normalTf * idf;
      }
      tfidf[entry.key] = vec;
    }

    return tfidf;
  }

  /// Cosine similarity between two sparse TF-IDF vectors.
  double _cosineSimilarity(
    Map<String, double> vecA,
    Map<String, double> vecB,
  ) {
    double dot = 0;
    double magA = 0;
    double magB = 0;

    for (final entry in vecA.entries) {
      magA += entry.value * entry.value;
      if (vecB.containsKey(entry.key)) {
        dot += entry.value * vecB[entry.key]!;
      }
    }
    for (final entry in vecB.entries) {
      magB += entry.value * entry.value;
    }

    final denom = sqrt(magA) * sqrt(magB);
    return denom == 0 ? 0 : dot / denom;
  }

  /// Weighted similarity between two dishes.
  double _dishSimilarity(
    Dish a,
    Dish b,
    Map<String, Map<String, double>> tfidf,
  ) {
    // Description cosine similarity
    final vecA = tfidf[a.id] ?? {};
    final vecB = tfidf[b.id] ?? {};
    final textSim = _cosineSimilarity(vecA, vecB);

    // Category match
    final catMatch = a.category == b.category ? 1.0 : 0.0;

    // Dietary match
    final dietMatch = a.isVeg == b.isVeg ? 1.0 : 0.0;

    // Price proximity (normalised inverse distance)
    final maxPrice = 500.0; // reasonable upper bound
    final priceDist = (a.price - b.price).abs() / maxPrice;
    final priceProx = 1.0 - priceDist.clamp(0.0, 1.0);

    return textSim * 0.40 +
        catMatch * 0.30 +
        dietMatch * 0.20 +
        priceProx * 0.10;
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Helpers
  // ──────────────────────────────────────────────────────────────────────────

  double _normalise(int value, int maxValue) {
    if (maxValue <= 0) return 0;
    return value / maxValue;
  }

  /// Diverse fallback for new users — pick one from each category, fill rest
  /// with highest-rated.
  List<Map<String, dynamic>> _diverseFallback(List<Dish> dishes, int count) {
    final byCategory = <String, List<Dish>>{};
    for (final d in dishes) {
      byCategory.putIfAbsent(d.category, () => []).add(d);
    }

    // Sort each category by rating descending
    for (final list in byCategory.values) {
      list.sort((a, b) => b.rating.compareTo(a.rating));
    }

    final picked = <String>{};
    final result = <Dish>[];

    // One best from each category
    for (final entry in byCategory.entries) {
      if (result.length >= count) break;
      final best = entry.value.first;
      result.add(best);
      picked.add(best.id);
    }

    // Fill remaining with top-rated not yet picked
    if (result.length < count) {
      final remaining = List<Dish>.from(dishes)
        ..removeWhere((d) => picked.contains(d.id))
        ..sort((a, b) => b.rating.compareTo(a.rating));
      for (final d in remaining) {
        if (result.length >= count) break;
        result.add(d);
      }
    }

    return result.map(_dishToMap).toList();
  }

  Map<String, dynamic> _dishToMap(Dish d) => {
        'name': d.name,
        'price': d.price,
        'rating': d.rating,
        'isVeg': d.isVeg,
        'category': d.category,
        'imageUrl': d.imageUrl,
        'description': d.description,
      };
}

// ──────────────────────────────────────────────────────────────────────────
// Internal data classes
// ──────────────────────────────────────────────────────────────────────────

class _UserProfile {
  final Map<String, int> dishFrequency;
  final Map<String, double> categoryWeight;
  final bool prefersVeg;
  final int totalOrders;
  final int maxDishFrequency;

  const _UserProfile({
    required this.dishFrequency,
    required this.categoryWeight,
    required this.prefersVeg,
    required this.totalOrders,
    required this.maxDishFrequency,
  });
}

class _ScoredDish {
  final Dish dish;
  final double score;
  const _ScoredDish(this.dish, this.score);
}
