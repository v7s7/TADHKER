// lib/services/ble_device_service.dart
//
// BLE implementation of DeviceService for TADHKER glasses.
// Now: does NOT auto-connect. You choose a device in the UI and we connect to it.
// Expects newline-separated JSON messages like:
// {"lat":25.362932,"lon":55.412003}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import 'device_service.dart';

class BleDeviceService implements DeviceService {
  BleDeviceService() {
    _ensureAdapterReady();
  }

  // --------------------------------------------------------------------------
  // CONFIG – NORDIC UART (NUS)
  // --------------------------------------------------------------------------

  /// Nordic UART service UUID.
  static final Guid _serviceUuid = Guid('6E400001-B5A3-F393-E0A9-E50E24DCCA9E');

  /// RX characteristic (device → app, notifications enabled).
  /// UUID: 6E400003-B5A3-F393-E0A9-E50E24DCCA9E
  static final Guid _rxCharUuid = Guid('6E400003-B5A3-F393-E0A9-E50E24DCCA9E');

  /// TX characteristic (app → device, for commands like speak).
  /// UUID: 6E400002-B5A3-F393-E0A9-E50E24DCCA9E
  static final Guid _txCharUuid = Guid('6E400002-B5A3-F393-E0A9-E50E24DCCA9E');

  // --------------------------------------------------------------------------
  // STATE
  // --------------------------------------------------------------------------

  final _eventsCtrl = StreamController<Map<String, dynamic>>.broadcast();

  BluetoothDevice? _device;
  BluetoothCharacteristic? _rxChar;
  BluetoothCharacteristic? _txChar;

  StreamSubscription<List<int>>? _rxSub;

  String _buffer = '';

  @override
  Stream<Map<String, dynamic>> events() => _eventsCtrl.stream;

  // --------------------------------------------------------------------------
  // ADAPTER PREP
  // --------------------------------------------------------------------------

  Future<void> _ensureAdapterReady() async {
    try {
      if (await FlutterBluePlus.isAvailable == false) {
        debugPrint(
          'BleDeviceService: Bluetooth LE not available on this device.',
        );
        return;
      }

      if (Platform.isAndroid) {
        try {
          await FlutterBluePlus.turnOn();
        } catch (_) {
          // user may refuse; we just won't be able to connect
        }
      }

      await FlutterBluePlus.adapterState
          .where((s) => s == BluetoothAdapterState.on)
          .first;
    } catch (e, st) {
      debugPrint('BleDeviceService: adapter init error: $e\n$st');
    }
  }

  // --------------------------------------------------------------------------
  // PUBLIC CONNECT/DISCONNECT – CALLED FROM UI
  // --------------------------------------------------------------------------

  /// Called from the BLE picker page when the user chooses a device.
  Future<void> connectToDevice(BluetoothDevice device) async {
    await _ensureAdapterReady();

    // Disconnect any previous device.
    try {
      if (_device != null) {
        final prevState = await _device!.connectionState.first;
        if (prevState == BluetoothConnectionState.connected) {
          await _device!.disconnect();
        }
      }
    } catch (_) {
      // ignore
    }

    _device = device;

    _eventsCtrl.add({
      'type': 'connection',
      'state': 'connecting',
      'deviceId': _device?.remoteId.str,
      'ts': DateTime.now().millisecondsSinceEpoch,
      'source': 'ble',
    });

    // Listen for disconnects
    _device!.connectionState.listen((state) {
      debugPrint('BleDeviceService: connection state = $state');
      if (state == BluetoothConnectionState.disconnected) {
        _eventsCtrl.add({
          'type': 'connection',
          'state': 'disconnected',
          'deviceId': _device?.remoteId.str,
          'ts': DateTime.now().millisecondsSinceEpoch,
          'source': 'ble',
        });
      }
    });

    try {
      await _device!.connect(
        license: License.free,
        timeout: const Duration(seconds: 15),
        autoConnect: false,
      );

      await _discoverAndBindCharacteristics();

      _eventsCtrl.add({
        'type': 'connection',
        'state': 'connected',
        'deviceId': _device?.remoteId.str,
        'ts': DateTime.now().millisecondsSinceEpoch,
        'source': 'ble',
      });
    } catch (e, st) {
      debugPrint('BleDeviceService: connect error: $e\n$st');
      _eventsCtrl.add({
        'type': 'connection',
        'state': 'error',
        'error': e.toString(),
        'deviceId': _device?.remoteId.str,
        'ts': DateTime.now().millisecondsSinceEpoch,
        'source': 'ble',
      });
    }
  }

  Future<void> disconnect() async {
    try {
      _rxSub?.cancel();
      _rxSub = null;

      if (_rxChar != null && _rxChar!.isNotifying) {
        try {
          await _rxChar!.setNotifyValue(false);
        } catch (_) {
          // ignore
        }
      }

      if (_device != null) {
        try {
          await _device!.disconnect();
        } catch (_) {
          // ignore
        }
      }
    } catch (e, st) {
      debugPrint('BleDeviceService.disconnect error: $e\n$st');
    }
  }

  // --------------------------------------------------------------------------
  // SERVICE / CHARACTERISTICS
  // --------------------------------------------------------------------------

  Future<void> _discoverAndBindCharacteristics() async {
    if (_device == null) return;

    final services = await _device!.discoverServices();
    BluetoothCharacteristic? rx;
    BluetoothCharacteristic? tx;

    for (final s in services) {
      if (s.uuid == _serviceUuid) {
        for (final c in s.characteristics) {
          if (c.uuid == _rxCharUuid) rx = c;
          if (c.uuid == _txCharUuid) tx = c;
        }
      }
    }

    _rxChar = rx;
    _txChar = tx;

    if (_rxChar == null) {
      debugPrint(
        'BleDeviceService: RX characteristic not found – check _serviceUuid / _rxCharUuid.',
      );
      return;
    }

    _rxSub?.cancel();
    _rxSub = _rxChar!.onValueReceived.listen(_onRxData);
    await _rxChar!.setNotifyValue(true);

    debugPrint('BleDeviceService: RX notifications enabled.');
  }

  // --------------------------------------------------------------------------
  // INCOMING DATA HANDLING
  // --------------------------------------------------------------------------

  void _onRxData(List<int> data) {
    final chunk = utf8.decode(data, allowMalformed: true);
    _buffer += chunk;

    // We expect newline-separated JSON lines.
    while (true) {
      final idx = _buffer.indexOf('\n');
      if (idx == -1) break;

      final line = _buffer.substring(0, idx).trim();
      _buffer = _buffer.substring(idx + 1);

      if (line.isEmpty) continue;

      try {
        final decoded = jsonDecode(line);
        if (decoded is Map<String, dynamic>) {
          final normalized = _normalizeEvent(decoded);
          _eventsCtrl.add(normalized);
        } else {
          debugPrint('BleDeviceService: non-map JSON received: $decoded');
        }
      } catch (e) {
        debugPrint('BleDeviceService: JSON parse error for "$line": $e');
      }
    }
  }

  Map<String, dynamic> _normalizeEvent(Map<String, dynamic> raw) {
    final map = Map<String, dynamic>.from(raw);
    final now = DateTime.now().millisecondsSinceEpoch;

    map['ts'] ??= now;
    map['source'] ??= 'ble';

    // Accept lat/lng or lat/lon/longitude
    final latRaw = map['lat'] ?? map['latitude'];
    final lonRaw = map['lng'] ?? map['lon'] ?? map['longitude'];

    if (latRaw is num && lonRaw is num) {
      map['type'] ??= 'location';
      map['lat'] = latRaw.toDouble();
      map['lng'] = lonRaw.toDouble();
    }

    return map;
  }

  // --------------------------------------------------------------------------
  // DeviceService API
  // --------------------------------------------------------------------------

  @override
  Future<void> sendSpeak(String text) async {
    if (_txChar == null) {
      debugPrint('BleDeviceService.sendSpeak: TX characteristic not ready.');
      return;
    }

    try {
      final payload = jsonEncode({'type': 'speak', 'text': text});
      final bytes = utf8.encode('$payload\n');
      await _txChar!.write(bytes, withoutResponse: false);
    } catch (e, st) {
      debugPrint('BleDeviceService.sendSpeak error: $e\n$st');
    }
  }

  @override
  Future<Map<String, dynamic>> getStatus() async {
    BluetoothConnectionState? conn;
    try {
      if (_device != null) {
        conn = await _device!.connectionState.first;
      }
    } catch (_) {
      conn = null;
    }

    final connected = conn == BluetoothConnectionState.connected;

    return {
      'connected': connected,
      'deviceId': _device?.remoteId.str,
      'name': _device?.localName,
      'source': 'ble',
    };
  }

  @override
  Future<void> dispose() async {
    try {
      await disconnect();
    } catch (_) {
      // ignore
    } finally {
      await _eventsCtrl.close();
    }
  }
}
