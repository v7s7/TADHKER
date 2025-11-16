import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'features/dashboard/dashboard_page.dart';
import 'features/patients/patients_page.dart';
import 'features/patients/patient_detail_page.dart';
import 'features/reminders/reminders_page.dart';
import 'features/alerts/alerts_page.dart';
import 'features/map/map_page.dart';
import 'features/chat/chat_page.dart';
import 'features/settings/settings_page.dart';
import 'features/ble/ble_devices_page.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

class Routes {
  static const dashboard = '/';
  static const patients = '/patients';
  static String patientDetail(String id) => '/patients/$id';
  static const reminders = '/reminders';
  static const alerts = '/alerts';
  static const map = '/map';
  static const chat = '/chat';
  static const settings = '/settings';
  static const bleDevices = '/ble-devices';
}

class AppRouter {
  static final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: Routes.dashboard,
    routes: [
      GoRoute(
        path: Routes.dashboard,
        name: 'dashboard',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: DashboardPage()),
      ),
      GoRoute(
        path: Routes.patients,
        name: 'patients',
        pageBuilder: (context, state) =>
            const MaterialPage(child: PatientsPage()),
        routes: [
          GoRoute(
            path: ':id',
            name: 'patient_detail',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id'] ?? '';
              return MaterialPage(child: PatientDetailPage(id: id));
            },
          ),
        ],
      ),
      GoRoute(
        path: Routes.reminders,
        name: 'reminders',
        pageBuilder: (context, state) =>
            const MaterialPage(child: RemindersPage()),
      ),
      GoRoute(
        path: Routes.alerts,
        name: 'alerts',
        pageBuilder: (context, state) =>
            const MaterialPage(child: AlertsPage()),
      ),
      GoRoute(
        path: Routes.map,
        name: 'map',
        pageBuilder: (context, state) => const MaterialPage(child: MapPage()),
      ),
      GoRoute(
        path: Routes.chat,
        name: 'chat',
        pageBuilder: (context, state) => const MaterialPage(child: ChatPage()),
      ),
      GoRoute(
        path: Routes.settings,
        name: 'settings',
        pageBuilder: (context, state) =>
            const MaterialPage(child: SettingsPage()),
      ),
      GoRoute(
        path: Routes.bleDevices,
        name: 'ble_devices',
        pageBuilder: (context, state) =>
            const MaterialPage(child: BleDevicesPage()),
      ),
    ],
    errorPageBuilder: (context, state) => MaterialPage(
      child: Scaffold(
        appBar: AppBar(title: const Text('Not found')),
        body: Center(child: Text(state.error?.toString() ?? 'Page not found')),
      ),
    ),
  );
}
