import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../core/theme/app_colors.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onFinished;

  const SplashScreen({super.key, required this.onFinished});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late VideoPlayerController _controller;
  bool _initialized = false;
  bool _transitioned = false;

  @override
  void initState() {
    super.initState();

    _controller = VideoPlayerController.asset('assets/images/loading_video.mp4');

    _controller.initialize().then((_) {
      if (mounted) {
        setState(() => _initialized = true);
        _controller.setVolume(0); // mute so autoplay works on web
        _controller.setLooping(false);
        _controller.play();
      }
    }).catchError((e) {
      // If video fails to load, skip straight to app
      debugPrint('Splash video error: $e');
      _finish();
    });

    // Listen for video end
    _controller.addListener(_videoListener);

    // Fallback: auto-transition after 1.5 seconds to speed up app loading
    Future.delayed(const Duration(milliseconds: 1500), () {
      _finish();
    });
  }

  void _videoListener() {
    final value = _controller.value;
    if (value.isInitialized &&
        value.position >= value.duration &&
        value.duration > Duration.zero) {
      _finish();
    }
  }

  void _finish() {
    if (!_transitioned && mounted) {
      _transitioned = true;
      widget.onFinished();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_videoListener);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: _initialized
            ? SizedBox(
                width: 280,
                height: 280,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: _controller.value.aspectRatio,
                    child: VideoPlayer(_controller),
                  ),
                ),
              )
            : const CircularProgressIndicator(
                color: AppColors.primary,
              ),
      ),
    );
  }
}
