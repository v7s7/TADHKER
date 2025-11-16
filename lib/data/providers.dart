// lib/data/providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../services/device_service.dart';
import '../services/ble_device_service.dart';
import 'fake_repository.dart';

/// Single instance of FakeRepository
final fakeRepositoryProvider = Provider<FakeRepository>((ref) {
  return FakeRepository();
});

/// DeviceService – now using real BLE (Nordic UART via BleDeviceService).
final deviceServiceProvider = Provider<DeviceService>((ref) {
  final service = BleDeviceService();
  ref.onDispose(service.dispose);
  return service;
});

/// Raw event stream coming from the device layer.
final deviceEventsProvider = StreamProvider<Map<String, dynamic>>((ref) {
  final service = ref.watch(deviceServiceProvider);
  return service.events();
});

/// --- Device connection state (for Bluetooth icon / header) ---

class DeviceConnectionNotifier extends Notifier<bool> {
  @override
  bool build() {
    final deviceService = ref.watch(deviceServiceProvider);

    // Initial snapshot from getStatus()
    deviceService.getStatus().then((status) {
      final connected = status['connected'] == true;
      if (state != connected) {
        state = connected;
      }
    });

    // Listen to connection events from BleDeviceService
    ref.listen(deviceEventsProvider, (prev, next) {
      next.whenData((event) {
        if (event['type'] == 'connection') {
          final connected = event['state'] == 'connected';
          if (state != connected) {
            state = connected;
          }
        }
      });
    });

    // Default: disconnected
    return false;
  }
}

final deviceConnectedProvider =
    NotifierProvider<DeviceConnectionNotifier, bool>(
      DeviceConnectionNotifier.new,
    );

/// Patients (read-only for now)
final patientsProvider = Provider<List<Patient>>((ref) {
  final repo = ref.watch(fakeRepositoryProvider);
  return repo.getPatients();
});

/// --- Reminders state (mutable: enable/disable) ---

class RemindersNotifier extends Notifier<List<Reminder>> {
  @override
  List<Reminder> build() {
    final repo = ref.watch(fakeRepositoryProvider);
    return repo.getReminders();
  }

  void toggleEnabled(String reminderId) {
    state = [
      for (final r in state)
        if (r.id == reminderId)
          Reminder(
            id: r.id,
            patientId: r.patientId,
            title: r.title,
            schedule: r.schedule,
            isContextual: r.isContextual,
            enabled: !r.enabled,
          )
        else
          r,
    ];
  }
}

final remindersProvider = NotifierProvider<RemindersNotifier, List<Reminder>>(
  RemindersNotifier.new,
);

/// Reminders filtered by patient
final remindersForPatientProvider = Provider.family<List<Reminder>, String>((
  ref,
  patientId,
) {
  final reminders = ref.watch(remindersProvider);
  return reminders.where((r) => r.patientId == patientId).toList();
});

/// --- Alerts state (mutable: mark read/unread) ---

class AlertsNotifier extends Notifier<List<AlertItem>> {
  @override
  List<AlertItem> build() {
    final repo = ref.watch(fakeRepositoryProvider);
    return repo.getAlerts();
  }

  void markRead(String alertId) {
    state = [
      for (final a in state)
        if (a.id == alertId)
          AlertItem(
            id: a.id,
            type: a.type,
            title: a.title,
            subtitle: a.subtitle,
            time: a.time,
            patientName: a.patientName,
            unread: false,
          )
        else
          a,
    ];
  }

  void markUnread(String alertId) {
    state = [
      for (final a in state)
        if (a.id == alertId)
          AlertItem(
            id: a.id,
            type: a.type,
            title: a.title,
            subtitle: a.subtitle,
            time: a.time,
            patientName: a.patientName,
            unread: true,
          )
        else
          a,
    ];
  }
}

final alertsProvider = NotifierProvider<AlertsNotifier, List<AlertItem>>(
  AlertsNotifier.new,
);

/// Alerts filtered by patientId (via name mapping)
final alertsForPatientProvider = Provider.family<List<AlertItem>, String>((
  ref,
  patientId,
) {
  final repo = ref.watch(fakeRepositoryProvider);
  return repo.alertsFor(patientId);
});

/// Unread alerts count (for dashboard badge)
final unreadAlertsCountProvider = Provider<int>((ref) {
  final alerts = ref.watch(alertsProvider);
  return alerts.where((a) => a.unread).length;
});

/// Active patients count (for dashboard)
final activePatientsCountProvider = Provider<int>((ref) {
  final patients = ref.watch(patientsProvider);
  return patients.where((p) => p.status == PatientStatus.active).length;
});

/// Single patient by id
final patientByIdProvider = Provider.family<Patient?, String>((ref, patientId) {
  final patients = ref.watch(patientsProvider);
  try {
    return patients.firstWhere((p) => p.id == patientId);
  } catch (_) {
    return null;
  }
});

/// --- Live locations (latest lat/lon per patient id) ---
/// We treat all incoming GPS from the glasses as belonging to patient 'p1'.
/// Default location for p1 before any BLE update:
/// lat = 25.3897566, lon = 55.5081189

class LiveLocationsNotifier extends Notifier<Map<String, GeoPointLite>> {
  @override
  Map<String, GeoPointLite> build() {
    // Listen to the device stream and update state with latest coords.
    ref.listen(deviceEventsProvider, (prev, next) {
      next.whenData((event) {
        // Serial monitor sends only lat / lon (caregiver name ignored).
        final latNum = (event['lat'] ?? event['latitude']) as num?;
        final lonNum =
            (event['lon'] ?? event['lng'] ?? event['longitude']) as num?;

        if (latNum == null || lonNum == null) return;

        state = {
          ...state,
          'p1': GeoPointLite(latNum.toDouble(), lonNum.toDouble()),
        };
      });
    });

    // Initial default location for p1
    return const {'p1': GeoPointLite(25.3897566, 55.5081189)};
  }
}

/// Map<patientId, GeoPointLite>
final liveLocationsProvider =
    NotifierProvider<LiveLocationsNotifier, Map<String, GeoPointLite>>(
      LiveLocationsNotifier.new,
    );
