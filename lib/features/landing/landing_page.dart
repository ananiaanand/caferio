import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:visibility_detector/visibility_detector.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  final String _heroImage = 'assets/images/pizza2.png';

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/logo.png', height: 32),
            const SizedBox(width: 12),
            Text(
              'Caferio',
              style: AppTheme.headlineMd(context).copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 28,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ).animate().fade(duration: 800.ms).slideY(begin: -0.5, end: 0, curve: Curves.easeOutCubic),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // HERO SECTION
            SizedBox(
              height: screenHeight * 0.85,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    _heroImage,
                    fit: BoxFit.cover,
                  ).animate().fade(duration: 1200.ms, curve: Curves.easeOut),
                  
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.4),
                          Colors.black.withValues(alpha: 0.2),
                          AppColors.background,
                        ],
                      ),
                    ),
                  ),
                  
                  // Glassmorphism Content
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
                          width: MediaQuery.of(context).size.width * 0.85,
                          constraints: const BoxConstraints(maxWidth: 600),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Savor the Extraordinary',
                                style: AppTheme.headlineLg(context).copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  height: 1.2,
                                  fontSize: 42,
                                ),
                                textAlign: TextAlign.center,
                              ).animate().fade(delay: 400.ms, duration: 800.ms).slideY(begin: 0.2, curve: Curves.easeOutCubic),
                              
                              const SizedBox(height: 16),
                              
                              Text(
                                'Discover exclusive menus, order with ease, and track your culinary journey in real-time.',
                                style: AppTheme.bodyLg(context).copyWith(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  height: 1.5,
                                ),
                                textAlign: TextAlign.center,
                              ).animate().fade(delay: 600.ms, duration: 800.ms).slideY(begin: 0.2, curve: Curves.easeOutCubic),
                              
                              const SizedBox(height: 40),
                              
                              ElevatedButton(
                                onPressed: () => context.go('/home'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                                  elevation: 8,
                                  shadowColor: AppColors.primary.withValues(alpha: 0.5),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                ),
                                child: const Text(
                                  'Explore the Menu',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              )
                              .animate()
                              .fade(delay: 800.ms, duration: 800.ms)
                              .scale(begin: const Offset(0.8, 0.8), curve: Curves.easeOutBack)
                              .shimmer(delay: 2000.ms, duration: 1500.ms, color: Colors.white.withValues(alpha: 0.4)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // FEATURES SECTION
            Container(
              color: AppColors.background,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.marginMobile, vertical: 64),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'Why Choose Caferio?',
                    style: AppTheme.headlineMd(context).copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 32,
                    ),
                  ),
                  const SizedBox(height: 48),
                  
                  // Wrap feature list in a responsive builder
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth > 800;
                      
                      // Detailed descriptions
                      const trendingDesc = 'Stay updated with the most loved meals in your city. Our platform highlights dishes curated by expert chefs, ensuring every bite is a culinary masterpiece.';
                      const lightningDesc = 'Hot and fresh delivery guaranteed under 30 minutes. Our advanced routing algorithms ensure your food arrives exactly when you crave it most.';
                      const premiumDesc = 'We source ingredients from top-tier partnered restaurants and local farms. Experience farm-to-table quality without leaving the comfort of your home.';
                      
                      if (isWide) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _AnimatedFeatureCard(index: 0, title: 'Trending Dishes', description: trendingDesc, imageUrl: 'assets/images/paneer_tikka_pizza.jpg')),
                            const SizedBox(width: 24),
                            Expanded(child: _AnimatedFeatureCard(index: 1, title: 'Lightning Fast', description: lightningDesc, imageUrl: 'assets/images/smash_burger.png')),
                            const SizedBox(width: 24),
                            Expanded(child: _AnimatedFeatureCard(index: 2, title: 'Premium Quality', description: premiumDesc, imageUrl: 'assets/images/greek_cuisine_salad.jpg')),
                          ],
                        );
                      } else {
                        return Column(
                          children: [
                            _AnimatedFeatureCard(index: 0, title: 'Trending Dishes', description: trendingDesc, imageUrl: 'assets/images/paneer_tikka_pizza.jpg'),
                            const SizedBox(height: 24),
                            _AnimatedFeatureCard(index: 1, title: 'Lightning Fast', description: lightningDesc, imageUrl: 'assets/images/smash_burger.png'),
                            const SizedBox(height: 24),
                            _AnimatedFeatureCard(index: 2, title: 'Premium Quality', description: premiumDesc, imageUrl: 'assets/images/greek_cuisine_salad.jpg'),
                          ],
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedFeatureCard extends StatefulWidget {
  final int index;
  final String title;
  final String description;
  final String imageUrl;

  const _AnimatedFeatureCard({
    required this.index,
    required this.title,
    required this.description,
    required this.imageUrl,
  });

  @override
  State<_AnimatedFeatureCard> createState() => _AnimatedFeatureCardState();
}

class _AnimatedFeatureCardState extends State<_AnimatedFeatureCard> {
  bool _isVisible = false;

  @override
  Widget build(BuildContext context) {
    // Alternating slide direction based on index
    final double slideBegin = (widget.index % 2 == 0) ? -0.2 : 0.2;

    return VisibilityDetector(
      key: Key('feature_card_${widget.index}'),
      onVisibilityChanged: (info) {
        if (info.visibleFraction > 0.2 && !_isVisible) {
          if (mounted) {
            setState(() {
              _isVisible = true;
            });
          }
        }
      },
      child: _HoverableFeatureCard(
        title: widget.title,
        description: widget.description,
        imageUrl: widget.imageUrl,
      )
      .animate(target: _isVisible ? 1 : 0) // Trigger animation when visible
      .fade(duration: 600.ms)
      .slideX(begin: slideBegin, end: 0, curve: Curves.easeOutQuad),
    );
  }
}

class _HoverableFeatureCard extends StatefulWidget {
  final String title;
  final String description;
  final String imageUrl;

  const _HoverableFeatureCard({
    required this.title,
    required this.description,
    required this.imageUrl,
  });

  @override
  State<_HoverableFeatureCard> createState() => _HoverableFeatureCardState();
}

class _HoverableFeatureCardState extends State<_HoverableFeatureCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        transform: Matrix4.identity()..translate(0.0, _isHovered ? -8.0 : 0.0),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _isHovered ? AppColors.primary.withValues(alpha: 0.5) : AppColors.surfaceVariant,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: _isHovered ? AppColors.primary.withValues(alpha: 0.15) : const Color(0x05000000),
              blurRadius: _isHovered ? 24 : 10,
              offset: Offset(0, _isHovered ? 12 : 4),
            ),
          ],
        ),
        child: Column(
          children: [
            // Round Dish Picture
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _isHovered ? AppColors.primary : Colors.transparent,
                  width: 3,
                ),
                boxShadow: _isHovered ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  )
                ] : null,
              ),
              child: ClipOval(
                child: Image.asset(
                  widget.imageUrl,
                  width: 100,
                  height: 100,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              widget.title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              widget.description,
              style: const TextStyle(
                color: AppColors.secondary,
                fontSize: 15,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
