import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import '../../../../core/utils/app_initializer.dart';
import '../auth_providers.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  late VideoPlayerController _controller;
  bool _hasNavigated = false;
  Future<String>? _nextRouteFuture;

  @override
  void initState() {
    super.initState();
    // Resolve route in background while video plays so transition is instant
    _nextRouteFuture =
        AppInitializer.getNextRoute(ref.read(authRepositoryProvider));
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    _controller = VideoPlayerController.asset('assets/onboarding/splash.mp4');
    try {
      await _controller.initialize();
      await _controller.setVolume(0.0);
      await _controller.setLooping(false);

      if (!mounted) return;

      _controller.addListener(_videoListener);
      await _controller.play();

      // Fallback timer: duration + 200ms safety buffer to ensure complete playback
      final videoDuration = _controller.value.duration;
      Future.delayed(videoDuration + const Duration(milliseconds: 200), () {
        if (mounted && !_hasNavigated) {
          _navigateToNext();
        }
      });

      setState(() {});
    } catch (e) {
      debugPrint('Error initializing splash video: $e');
      // Graceful fallback if video fails on platform
      await Future.delayed(const Duration(seconds: 2));
      if (mounted && !_hasNavigated) {
        _navigateToNext();
      }
    }
  }

  void _videoListener() {
    if (!_hasNavigated && _controller.value.isInitialized) {
      final isFinished =
          _controller.value.position >= _controller.value.duration ||
              _controller.value.isCompleted;
      if (isFinished) {
        _navigateToNext();
      }
    }
  }

  Future<void> _navigateToNext() async {
    if (!mounted || _hasNavigated) return;
    _hasNavigated = true;

    final nextRoute = await (_nextRouteFuture ??
        AppInitializer.getNextRoute(ref.read(authRepositoryProvider)));

    if (mounted) {
      context.go(nextRoute);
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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: _controller.value.isInitialized
            ? SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _controller.value.size.width,
                    height: _controller.value.size.height,
                    child: VideoPlayer(_controller),
                  ),
                ),
              )
            : const SizedBox.expand(
                child: ColoredBox(color: Colors.white),
              ),
      ),
    );
  }
}
