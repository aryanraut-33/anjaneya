import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/anjaneya_tokens.dart';

/// Locked Figma `00-splash.png` launch screen featuring the monochrome Hanuman
/// artwork, metallic `ANJANEYA` wordmark, and a burnished-gold loading hairline.
class AnjaneyaSplashScreen extends StatefulWidget {
  const AnjaneyaSplashScreen({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 1600),
  });

  final VoidCallback onFinished;
  final Duration duration;

  @override
  State<AnjaneyaSplashScreen> createState() => _AnjaneyaSplashScreenState();
}

class _AnjaneyaSplashScreenState extends State<AnjaneyaSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double> _progress;
  late final Animation<double> _fadeIn;
  Timer? _doneTimer;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: widget.duration);
    _progress = CurvedAnimation(
      parent: _anim,
      curve: Curves.easeInOutCubic,
    );
    _fadeIn = CurvedAnimation(
      parent: _anim,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );
    _anim.forward();
    _doneTimer = Timer(widget.duration, () {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _doneTimer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AnjaneyaColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/splash-bg.jpg',
            fit: BoxFit.cover,
            alignment: const Alignment(0, -0.25),
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: AnjaneyaColors.background),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x33070709),
                  Color(0x11070709),
                  Color(0xD8070709),
                  Color(0xFF070709),
                ],
                stops: [0.0, 0.45, 0.78, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: FadeTransition(
              opacity: _fadeIn,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(36, 0, 36, 44),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Image.asset(
                      'assets/images/wordmark.png',
                      width: 260,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Text(
                        'ANJANEYA',
                        style: AnjaneyaTypography.displayTitle,
                      ),
                    ),
                    const SizedBox(height: 28),
                    AnimatedBuilder(
                      animation: _progress,
                      builder: (context, _) {
                        return ClipRRect(
                          borderRadius:
                              BorderRadius.circular(AnjaneyaRadius.pill),
                          child: SizedBox(
                            width: 156,
                            height: 2.5,
                            child: Stack(
                              children: [
                                Container(color: AnjaneyaColors.trackSecondary),
                                FractionallySizedBox(
                                  widthFactor: _progress.value.clamp(0.05, 1.0),
                                  child: Container(
                                    color: AnjaneyaColors.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
