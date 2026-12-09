import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core/services/app_controller.dart';
import 'core/theme/anjaneya_tokens.dart';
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
  });

  /// Optional injected [AppController] for deterministic widget tests.
  final AppController? controller;

  /// Displays the luxury launch splash screen (`00-splash.png`) on app start.
  final bool showSplash;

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
        home: AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _showingSplash
              ? AnjaneyaSplashScreen(
                  key: const ValueKey('splash'),
                  onFinished: () {
                    if (mounted) {
                      setState(() => _showingSplash = false);
                    }
                  },
                )
              : const AnjaneyaShell(key: ValueKey('shell')),
        ),
      ),
    );
  }
}
