import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../session_controller.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.session});

  final SessionController session;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.session.status == SessionStatus.checking) {
      widget.session.restore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.session.restoreError;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: AppTheme.softOrange,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(
                    Icons.apartment_rounded,
                    color: AppTheme.darkOrange,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Rusunawa UBBG',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 24),
                if (error == null) ...[
                  const CircularProgressIndicator(),
                  const SizedBox(height: 12),
                  const Text('Memeriksa sesi masuk...'),
                ] else ...[
                  Text(
                    error,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: widget.session.restore,
                    child: const Text('Coba lagi'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => context.go('/masuk'),
                    child: const Text('Lanjut ke halaman masuk'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
