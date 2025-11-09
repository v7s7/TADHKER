// TODO: device layer (mock/ble/wifi)
import 'dart:async';
import 'dart:math';

/// Abstract device layer so you can swap Mock/BLE/Wi-Fi later without touching UI.
abstract class DeviceService {
  /// Stream of event JSON-like maps coming from the glasses.
  Stream<Map<String, dynamic>> events();

  /// Ask the device to speak a short message (frontend mock: no real I/O).
  Future<void> sendSpeak(String text);

  /// Fetch a lightweight status snapshot (battery, fw, etc.).
  Future<Map<String, dynamic>> getStatus();

  /// Cleanup timers/streams.
  Future<void> dispose();
}

/// Frontend-only mock that emits random events periodically.
class MockDeviceService implements DeviceService {
  final _ctrl = StreamController<Map<String, dynamic>>.broadcast();
  Timer? _ticker;
  final _rnd = Random();

  MockDeviceService() {
    _ticker = Timer.periodic(const Duration(seconds: 6), (_) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final pool = <Map<String, dynamic>>[
        {
          "type": "recognized",
          "patientId": "p1",
          "name": "Sara",
          "personId": "c_sara",
          "confidence": 0.86,
          "ts": now
        },
        {
          "type": "unknown_face",
          "patientId": "p1",
          "snapshotUrl": "http://device/last.jpg",
          "ts": now
        },
        {
          "type": "location",
          "patientId": "p2",
          "lat": 25.405,
          "lng": 55.513,
          "acc": 9.2,
          "ts": now
        },
        {"type": "sos", "patientId": "p2", "ts": now},
        {
          "type": "battery",
          "patientId": "p3",
          "pct": max(10, _rnd.nextInt(90)),
          "ts": now
        },
      ];
      _ctrl.add(pool[_rnd.nextInt(pool.length)]);
    });
  }

  @override
  Stream<Map<String, dynamic>> events() => _ctrl.stream;

  @override
  Future<void> sendSpeak(String text) async {
    await Future.delayed(const Duration(milliseconds: 150));
    _ctrl.add({
      "type": "log",
      "message": "speak: $text",
      "ts": DateTime.now().millisecondsSinceEpoch
    });
  }

  @override
  Future<Map<String, dynamic>> getStatus() async {
    await Future.delayed(const Duration(milliseconds: 120));
    return {"battery": 76, "fw": "mock-1.0.0"};
  }

  @override
  Future<void> dispose() async {
    _ticker?.cancel();
    await _ctrl.close();
  }
}
