import 'package:flutter/material.dart';
import 'pixel.dart';
import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'state.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(AppScope(state: AppState(), child: const JobApp()));
}

class JobApp extends StatelessWidget {
  const JobApp({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return MaterialApp(
      title: 'Personal Job Tracker',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: s.themeMode,
      home: const Gate(),
    );
  }
}

class Gate extends StatefulWidget {
  const Gate({super.key});
  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  bool _minSplash = false;

  @override
  void initState() {
    super.initState();
    AppScope.read(context).load();
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _minSplash = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (!s.ready || !_minSplash) return const SplashScreen();
    if (s.active == null) return const ProfileEditorScreen(firstRun: true);
    return const HomeShell();
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Px.deepPurple,
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.elasticOut,
            builder: (context, v, child) => Transform.scale(scale: v, child: child),
            child: const PixelArt('briefcase', size: 120),
          ),
          const SizedBox(height: 24),
          const Text(
            'PERSONAL\nJOB TRACKER',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w900,
                fontSize: 26,
                color: Colors.white,
                letterSpacing: 2),
          ),
          const SizedBox(height: 12),
          const Text('summoning your career quest…',
              style: TextStyle(color: Colors.white70, fontFamily: 'monospace')),
        ]),
      ),
    );
  }
}
