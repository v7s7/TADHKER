// Simple frontend-only models for TADHKER Connect.
// You can replace these with freezed/json_serializable later if needed.

enum PatientStatus { active, offline }

enum AlertType { sos, unknownFace, recognized, missedMedicine, geofence, batteryLow }

class Patient {
  final String id;
  final String name;
  final PatientStatus status;
  final int battery;          // 0..100
  final String lastSeen;      // human-readable "2 min ago"
  final String locationText;  // "Ajman, UAE"
  final String? deviceId;

  const Patient({
    required this.id,
    required this.name,
    required this.status,
    required this.battery,
    required this.lastSeen,
    required this.locationText,
    this.deviceId,
  });

  bool get isActive => status == PatientStatus.active;

  Patient copyWith({
    String? id,
    String? name,
    PatientStatus? status,
    int? battery,
    String? lastSeen,
    String? locationText,
    String? deviceId,
  }) {
    return Patient(
      id: id ?? this.id,
      name: name ?? this.name,
      status: status ?? this.status,
      battery: battery ?? this.battery,
      lastSeen: lastSeen ?? this.lastSeen,
      locationText: locationText ?? this.locationText,
      deviceId: deviceId ?? this.deviceId,
    );
  }
}

class Contact {
  final String id;
  final String patientId;
  final String name;
  final String relation; // e.g., "Daughter"
  final List<String> photoUrls; // optional

  const Contact({
    required this.id,
    required this.patientId,
    required this.name,
    required this.relation,
    this.photoUrls = const [],
  });
}

class Reminder {
  final String id;
  final String patientId;
  final String title;     // "Donepezil 5mg"
  final String schedule;  // "Daily • 8:00 PM" or "Context • When recognizing Sara"
  final bool isContextual;
  final bool enabled;

  const Reminder({
    required this.id,
    required this.patientId,
    required this.title,
    required this.schedule,
    required this.isContextual,
    required this.enabled,
  });

  Reminder copyWith({bool? enabled}) =>
      Reminder(
        id: id,
        patientId: patientId,
        title: title,
        schedule: schedule,
        isContextual: isContextual,
        enabled: enabled ?? this.enabled,
      );
}

class AlertItem {
  final String id;
  final AlertType type;
  final String title;
  final String subtitle;
  final String time;        // "Today • 10:32"
  final String patientName;
  final bool unread;

  const AlertItem({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.patientName,
    this.unread = false,
  });

  AlertItem copyWith({bool? unread}) =>
      AlertItem(
        id: id,
        type: type,
        title: title,
        subtitle: subtitle,
        time: time,
        patientName: patientName,
        unread: unread ?? this.unread,
      );
}

class DeviceBinding {
  final String patientName;
  final String deviceId;

  const DeviceBinding({
    required this.patientName,
    required this.deviceId,
  });
}

class GeoPointLite {
  final double lat;
  final double lng;
  final double? acc; // meters
  const GeoPointLite(this.lat, this.lng, {this.acc});
}
