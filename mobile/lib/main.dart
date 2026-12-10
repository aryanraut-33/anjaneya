import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core/services/app_controller.dart';
import 'core/theme/anjaneya_tokens.dart';
import 'features/profile/profile_setup_screen.dart';
import 'features/shell/anjaneya_shell.dart';
import 'features/splash/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AnjaneyaApp());
}

class AnjaneyaApp extends StatefulWidget {
  const AnjaneyaApp({
    super.key,
    this.controller,
    this.showSplash = true,
    this.enforceOnboarding = true,
  });

  /// Optional injected [AppController] for deterministic widget tests.
  final AppController? controller;

  /// Displays the luxury launch splash screen (`00-splash.png`) on app start.
  final bool showSplash;

  /// When true (default), first-time users complete Profile Setup before
  /// entering [AnjaneyaShell].
  final bool enforceOnboarding;

  @override
  State<AnjaneyaApp> createState() => _AnjaneyaAppState();
}

class _AnjaneyaAppState extends State<AnjaneyaApp> {
  late final AppController _controller;
  late final bool _ownsController;
  late bool _showingSplash;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AppController();
    _showingSplash = widget.showSplash;
    unawaited(_controller.initialize());
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: _controller,
      child: MaterialApp(
        title: 'Anjaneya',
        debugShowCheckedModeBanner: false,
        theme: AnjaneyaTheme.dark(),
        home: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final Widget child;
            if (_showingSplash) {
              child = AnjaneyaSplashScreen(
                key: const ValueKey('splash'),
                onFinished: () {
                  if (mounted) {
                    setState(() => _showingSplash = false);
                  }
                },
              );
            } else if (!_controller.isInitialized) {
              child = const Scaffold(
                key: ValueKey('booting'),
                backgroundColor: AnjaneyaColors.background,
                body: SizedBox.shrink(),
              );
            } else if (widget.enforceOnboarding &&
                !_controller.hasCompletedProfileSetup) {
              child = const ProfileSetupScreen(
                key: ValueKey('profile_setup'),
              );
            } else {
              child = const AnjaneyaShell(key: ValueKey('shell'));
            }

            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 420),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: child,
            );
          },
        ),
      ),
    );
  }
}
