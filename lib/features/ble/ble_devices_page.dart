// lib/features/ble/ble_devices_page.dart
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../services/ble_device_service.dart';

class BleDevicesPage extends ConsumerStatefulWidget {
  const BleDevicesPage({super.key});

  @override
  ConsumerState<BleDevicesPage> createState() => _BleDevicesPageState();
}

class _BleDevicesPageState extends ConsumerState<BleDevicesPage> {
  final List<ScanResult> _results = [];
  StreamSubscription<List<ScanResult>>? _scanSub;
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    _startScan();
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    FlutterBluePlus.stopScan();
    super.dispose();
  }

  Future<void> _startScan() async {
    setState(() {
      _results.clear();
      _isScanning = true;
    });

    _scanSub?.cancel();
    _scanSub = FlutterBluePlus.scanResults.listen((results) {
      setState(() {
        _results
          ..clear()
          ..addAll(results);
      });
    });

    try {
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 8),
        androidUsesFineLocation: true,
      );
    } catch (e) {
      debugPrint('BleDevicesPage: startScan error: $e');
    } finally {
      if (!mounted) return;
      setState(() => _isScanning = false);
    }
  }

  Future<void> _onTapDevice(ScanResult r) async {
    final service = ref.read(deviceServiceProvider);
    if (service is! BleDeviceService) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('BLE service not available')),
      );
      return;
    }

    _scanSub?.cancel();
    await FlutterBluePlus.stopScan();
    setState(() => _isScanning = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Connecting to ${_deviceLabel(r.device)}...')),
    );

    await service.connectToDevice(r.device);

    if (!mounted) return;

    // Go back (Dashboard will see deviceConnectedProvider == true)
    context.pop();
  }

  String _deviceLabel(BluetoothDevice d) {
    final name = d.localName;
    if (name.isNotEmpty) return name;
    return d.remoteId.str;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Select device'),
        actions: [
          IconButton(
            icon: Icon(_isScanning ? Icons.sync : Icons.refresh),
            onPressed: _isScanning ? null : _startScan,
          ),
        ],
      ),
      body: _results.isEmpty
          ? Center(
              child: Text(
                _isScanning
                    ? 'Scanning for devices…'
                    : 'No devices found.\nTap refresh to scan again.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            )
          : ListView.separated(
              itemCount: _results.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final r = _results[i];
                final d = r.device;
                final name = d.localName.isEmpty ? '(no name)' : d.localName;
                final id = d.remoteId.str;

                return ListTile(
                  leading: const Icon(Icons.bluetooth),
                  title: Text(name),
                  subtitle: Text(id),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _onTapDevice(r),
                );
              },
            ),
    );
  }
}
