import 'package:device_frame/device_frame.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/session_controller.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/auth/screens/splash_screen.dart';
import 'features/housing/models/booking_receipt.dart';
import 'features/housing/models/announcement.dart';
import 'features/housing/screens/booking_screen.dart';
import 'features/housing/screens/booking_success_screen.dart';
import 'features/housing/screens/housing_home_screen.dart';
import 'features/housing/screens/room_detail_screen.dart';
import 'features/housing/screens/room_list_screen.dart';
import 'features/resident/resident_repository.dart';
import 'features/resident/screens/announcements_screen.dart';
import 'features/resident/screens/admin_bookings_screen.dart';
import 'features/resident/screens/booking_history_screen.dart';
import 'features/resident/screens/complaints_screen.dart';
import 'features/resident/screens/damage_reports_screen.dart';
import 'features/resident/screens/handover_screen.dart';
import 'features/resident/screens/profile_screen.dart';
import 'features/resident/screens/support_chat_screen.dart';

/// Bingkai HP hanya tampil di Chrome saat jendela lebar.
/// Matikan dengan: flutter run -d chrome --dart-define=DEVICE_FRAME=false
const bool _showDeviceFrame = bool.fromEnvironment(
  'DEVICE_FRAME',
  defaultValue: true,
);

class RusunawaApp extends StatefulWidget {
  const RusunawaApp({super.key, required this.session, required this.housing});

  final SessionController session;
  final ResidentRepository housing;

  @override
  State<RusunawaApp> createState() => _RusunawaAppState();
}

class _RusunawaAppState extends State<RusunawaApp> {
  late final GoRouter _router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: widget.session,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final isSplash = location == '/splash';
      final isAuthPage = location == '/daftar' || location == '/masuk';

      if (widget.session.status == SessionStatus.checking) {
        return isSplash ? null : '/splash';
      }

      if (widget.session.status == SessionStatus.unavailable) {
        return isSplash || location == '/masuk' ? null : '/splash';
      }

      if (widget.session.status == SessionStatus.signedIn) {
        if (location == '/booking-sukses' && state.extra is! BookingReceipt) {
          return '/beranda';
        }
        if (location.startsWith('/admin/') &&
            widget.session.user?.role != 'admin') {
          return '/beranda';
        }
        if (widget.session.user?.role == 'admin' &&
            (location == '/kamar' ||
                location.startsWith('/kamar/') ||
                location.startsWith('/booking/'))) {
          return '/admin/bookings';
        }
        return isSplash || isAuthPage ? '/beranda' : null;
      }

      if (isSplash) {
        return '/daftar';
      }

      return isAuthPage ? null : '/daftar';
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => SplashScreen(session: widget.session),
      ),
      GoRoute(
        path: '/daftar',
        builder: (context, state) => RegisterScreen(session: widget.session),
      ),
      GoRoute(
        path: '/masuk',
        builder: (context, state) => LoginScreen(session: widget.session),
      ),
      GoRoute(
        path: '/beranda',
        builder: (context, state) => HousingHomeScreen(
          user: widget.session.user!,
          repository: widget.housing,
        ),
      ),
      GoRoute(
        path: '/kamar',
        builder: (context, state) => RoomListScreen(repository: widget.housing),
      ),
      GoRoute(
        path: '/kamar/:roomId',
        builder: (context, state) => RoomDetailScreen(
          roomId: int.parse(state.pathParameters['roomId']!),
          repository: widget.housing,
        ),
      ),
      GoRoute(
        path: '/booking/:roomId',
        builder: (context, state) => BookingScreen(
          roomId: int.parse(state.pathParameters['roomId']!),
          repository: widget.housing,
        ),
      ),
      GoRoute(
        path: '/booking-sukses',
        builder: (context, state) =>
            BookingSuccessScreen(receipt: state.extra! as BookingReceipt),
      ),
      GoRoute(
        path: '/pengumuman',
        builder: (context, state) =>
            AnnouncementsScreen(repository: widget.housing),
      ),
      GoRoute(
        path: '/pengumuman/:announcementId',
        builder: (context, state) {
          final announcement = state.extra;
          if (announcement is! Announcement) {
            return AnnouncementsScreen(repository: widget.housing);
          }
          return AnnouncementDetailScreen(
            announcement: announcement,
            repository: widget.housing,
          );
        },
      ),
      GoRoute(
        path: '/booking-saya',
        builder: (context, state) =>
            BookingHistoryScreen(repository: widget.housing),
      ),
      GoRoute(
        path: '/profil',
        builder: (context, state) =>
            ProfileScreen(user: widget.session.user!, session: widget.session),
      ),
      GoRoute(
        path: '/laporan',
        builder: (context, state) =>
            DamageReportsScreen(repository: widget.housing),
      ),
      GoRoute(
        path: '/laporan/baru',
        builder: (context, state) =>
            DamageReportFormScreen(repository: widget.housing),
      ),
      GoRoute(
        path: '/keluhan',
        builder: (context, state) =>
            ComplaintsScreen(repository: widget.housing),
      ),
      GoRoute(
        path: '/keluhan/baru',
        builder: (context, state) =>
            ComplaintFormScreen(repository: widget.housing),
      ),
      GoRoute(
        path: '/serah-terima',
        builder: (context, state) => HandoverScreen(repository: widget.housing),
      ),
      GoRoute(
        path: '/chat',
        builder: (context, state) =>
            SupportChatScreen(repository: widget.housing),
      ),
      GoRoute(
        path: '/admin/bookings',
        builder: (context, state) =>
            AdminBookingsScreen(repository: widget.housing),
      ),
      GoRoute(
        path: '/admin/chat',
        builder: (context, state) =>
            AdminSupportInboxScreen(repository: widget.housing),
      ),
      GoRoute(
        path: '/admin/keluhan',
        builder: (context, state) =>
            AdminComplaintsScreen(repository: widget.housing),
      ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    widget.session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Rusunawa UBBG',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: (context, child) {
        final app = child ?? const SizedBox.shrink();

        // HP asli, emulator, dan jendela sempit: tampil apa adanya.
        final isWideWeb =
            kIsWeb && MediaQuery.sizeOf(context).width >= 700;
        if (!_showDeviceFrame || !isWideWeb) {
          return app;
        }

        // Chrome lebar: tampilkan di dalam bingkai HP.
        return ColoredBox(
          color: AppTheme.canvas,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FittedBox(
                child: DeviceFrame(
                  device: Devices.android.samsungGalaxyS20,
                  screen: app,
                ),
              ),
            ),
          ),
        );
      },
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
      routerConfig: _router,
    );
  }
}