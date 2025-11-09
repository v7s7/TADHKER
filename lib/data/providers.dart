import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import 'fake_repository.dart';

/// Single instance of FakeRepository
final fakeRepositoryProvider = Provider<FakeRepository>((ref) {
  return FakeRepository();
});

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

final remindersProvider =
    NotifierProvider<RemindersNotifier, List<Reminder>>(RemindersNotifier.new);

/// Reminders filtered by patient
final remindersForPatientProvider =
    Provider.family<List<Reminder>, String>((ref, patientId) {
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

final alertsProvider =
    NotifierProvider<AlertsNotifier, List<AlertItem>>(AlertsNotifier.new);

/// Alerts filtered by patientId (via name mapping)
final alertsForPatientProvider =
    Provider.family<List<AlertItem>, String>((ref, patientId) {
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
final patientByIdProvider =
    Provider.family<Patient?, String>((ref, patientId) {
  final patients = ref.watch(patientsProvider);
  try {
    return patients.firstWhere((p) => p.id == patientId);
  } catch (_) {
    return null;
  }
});
