import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class AppImage {
  static ImageProvider provider(String url) {
    if (url.startsWith('http') || url.startsWith('https')) {
      return NetworkImage(url);
    } else {
      return AssetImage(url);
    }
  }

  static Widget widget(
    String url, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
  }) {
    if (url.startsWith('http') || url.startsWith('https')) {
      return Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => Container(
          width: width,
          height: height,
          color: AppColors.surfaceContainerLow,
          alignment: Alignment.center,
          child: const Icon(Icons.restaurant, color: AppColors.secondary, size: 24),
        ),
      );
    } else {
      return Image.asset(
        url,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => Container(
          width: width,
          height: height,
          color: AppColors.surfaceContainerLow,
          alignment: Alignment.center,
          child: const Icon(Icons.restaurant, color: AppColors.secondary, size: 24),
        ),
      );
    }
  }
}
