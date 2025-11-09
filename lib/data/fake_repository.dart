import '../models/models.dart';

/// Centralized dummy data used by the whole app.
/// Later you can swap this with real backend/device data.
class FakeRepository {
  final List<Patient> _patients = [
    Patient(
      id: 'p1',
      name: 'Ahmed Mohammed Al Shamsi',
      status: PatientStatus.active,
      battery: 82,
      lastSeen: '2 min ago',
      locationText: 'Ajman, UAE',
    ),
    Patient(
      id: 'p2',
      name: 'Fatima Saeed',
      status: PatientStatus.offline,
      battery: 45,
      lastSeen: '25 min ago',
      locationText: 'Sharjah, UAE',
    ),
    Patient(
      id: 'p3',
      name: 'Hamad Khalid',
      status: PatientStatus.active,
      battery: 91,
      lastSeen: '10 min ago',
      locationText: 'Dubai, UAE',
    ),
  ];

  final List<Reminder> _reminders = [
    Reminder(
      id: 'r1',
      patientId: 'p1',
      title: 'Donepezil 5mg',
      schedule: 'Daily • 8:00 PM',
      isContextual: false,
      enabled: true,
    ),
    Reminder(
      id: 'r2',
      patientId: 'p1',
      title: 'Greet Sara: “This is your daughter.”',
      schedule: 'Context • When recognizing Sara',
      isContextual: true,
      enabled: true,
    ),
    Reminder(
      id: 'r3',
      patientId: 'p2',
      title: 'Hydration',
      schedule: 'Every 2 hours • 9:00–21:00',
      isContextual: false,
      enabled: true,
    ),
    Reminder(
      id: 'r4',
      patientId: 'p2',
      title: 'Ask Hassan for help',
      schedule: 'Context • When recognizing Hassan',
      isContextual: true,
      enabled: false,
    ),
  ];

  final List<AlertItem> _alerts = [
    AlertItem(
      id: 'a1',
      type: AlertType.sos,
      title: 'SOS pressed',
      subtitle: 'Cancelled after 10s',
      time: 'Today • 09:01',
      patientName: 'Ahmed Mohammed Al Shamsi',
      unread: true,
    ),
    AlertItem(
      id: 'a2',
      type: AlertType.unknownFace,
      title: 'Unknown face detected',
      subtitle: 'Snapshot saved on device',
      time: 'Today • 09:15',
      patientName: 'Ahmed Mohammed Al Shamsi',
      unread: false,
    ),
    AlertItem(
      id: 'a3',
      type: AlertType.recognized,
      title: 'Recognized Sara (0.87)',
      subtitle: 'Greeting played to patient',
      time: 'Today • 10:32',
      patientName: 'Ahmed Mohammed Al Shamsi',
      unread: false,
    ),
    AlertItem(
      id: 'a4',
      type: AlertType.missedMedicine,
      title: 'Missed medicine',
      subtitle: 'Donepezil 5mg (8:00 AM)',
      time: 'Today • 08:20',
      patientName: 'Fatima Saeed',
      unread: true,
    ),
    AlertItem(
      id: 'a5',
      type: AlertType.geofence,
      title: 'Left Home zone',
      subtitle: 'Sharjah • radius 200m',
      time: 'Today • 08:44',
      patientName: 'Fatima Saeed',
      unread: false,
    ),
    AlertItem(
      id: 'a6',
      type: AlertType.batteryLow,
      title: 'Battery low (15%)',
      subtitle: 'Please charge the device',
      time: 'Yesterday • 19:01',
      patientName: 'Hamad Khalid',
      unread: false,
    ),
  ];

  /// --- Public accessors ---

  List<Patient> getPatients() => _patients;
  List<Reminder> getReminders() => _reminders;
  List<AlertItem> getAlerts() => _alerts;

  Patient? findPatient(String id) {
    try {
      return _patients.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  List<Reminder> remindersFor(String patientId) =>
      _reminders.where((r) => r.patientId == patientId).toList();

  /// Alerts filtered by patientId.
  /// AlertItem has no patientId, so we match by patientName.
  List<AlertItem> alertsFor(String patientId) {
    final patient = findPatient(patientId);
    if (patient == null) return const [];
    return _alerts.where((a) => a.patientName == patient.name).toList();
  }
}
