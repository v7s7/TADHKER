// lib/services/device_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:math';

/// Abstract device layer so you can swap Mock/BLE/Wi-Fi/Serial later.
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

/// Frontend-only mock that emits events in the SAME SHAPE as your serial JSON.
class MockDeviceService implements DeviceService {
  final _ctrl = StreamController<Map<String, dynamic>>.broadcast();
  Timer? _ticker;
  final _rnd = Random();

  MockDeviceService() {
    _ticker = Timer.periodic(const Duration(seconds: 4), (_) {
      final now = DateTime.now().millisecondsSinceEpoch;

      // Simulate your JSON format: {name, lat, lon}
      final pool = <Map<String, dynamic>>[
        {
          "name": "Mahra AlAli",
          "lat": 25.362932 + _rnd.nextDouble() * 0.00001,
          "lon": 55.412003 + _rnd.nextDouble() * 0.00001,
          "ts": now,
        },
        {
          "name": "Salama Almaazmi",
          "lat": 25.362938 + _rnd.nextDouble() * 0.00001,
          "lon": 55.412005 + _rnd.nextDouble() * 0.00001,
          "ts": now,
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
      "ts": DateTime.now().millisecondsSinceEpoch,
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

/// Optional: real passthrough service – you feed each serial line here.
class PassthroughDeviceService implements DeviceService {
  final _ctrl = StreamController<Map<String, dynamic>>.broadcast();

  @override
  Stream<Map<String, dynamic>> events() => _ctrl.stream;

  /// Call this from whatever code reads the serial port.
  void feedRawJsonLine(String line) {
    try {
      final decoded = jsonDecode(line);
      if (decoded is Map<String, dynamic>) {
        // Normalise a bit: add timestamp if missing.
        decoded.putIfAbsent("ts", () => DateTime.now().millisecondsSinceEpoch);
        _ctrl.add(decoded);
      }
    } catch (_) {
      // ignore malformed lines
    }
  }

  @override
  Future<void> sendSpeak(String text) async {
    // Hook to your device later if needed
  }

  @override
  Future<Map<String, dynamic>> getStatus() async {
    return {"battery": 0, "fw": "unknown"};
  }

  @override
  Future<void> dispose() async {
    await _ctrl.close();
  }
}
