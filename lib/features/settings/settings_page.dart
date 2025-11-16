import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app_router.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  // --- Dummy profile state
  final _nameCtrl = TextEditingController(text: "Aisha Al Noaimi");
  final _emailCtrl = TextEditingController(text: "aisha@example.com");

  // --- Dummy notification toggles
  bool _notifSOS = true;
  bool _notifUnknown = true;
  bool _notifRecognized = false;
  bool _notifMedicine = true;
  bool _notifGeofence = true;
  bool _notifBattery = false;

  // --- Dummy devices bound to patients
  final List<_DeviceBinding> _bindings = [
    _DeviceBinding(
      patientName: "Ahmed Mohammed Al Shamsi",
      deviceId: "GLASS-2A9C",
    ),
    _DeviceBinding(patientName: "Salama Ali", deviceId: "GLASS-7F10"),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.go(Routes.dashboard)),
        title: const Text("Settings"),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile
          Text(
            "Profile",
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: "Full name",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: "Email",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: () {
                        // Frontend-only
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Profile saved (dummy)"),
                          ),
                        );
                      },
                      icon: const Icon(Icons.save_outlined),
                      label: const Text("Save"),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Devices
          Text(
            "Devices",
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (final b in _bindings) ...[
                  ListTile(
                    leading: const Icon(Icons.smart_toy_outlined),
                    title: Text(b.patientName),
                    subtitle: Text("Device ID: ${b.deviceId}"),
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == "rename") _renameDevice(b);
                        if (v == "unpair") _unpairDevice(b);
                      },
                      itemBuilder: (ctx) => const [
                        PopupMenuItem(value: "rename", child: Text("Rename…")),
                        PopupMenuItem(value: "unpair", child: Text("Unpair")),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _pairNewDevice,
                        icon: const Icon(Icons.link),
                        label: const Text("Pair new device"),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Connect",
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Notifications
          Text(
            "Notifications",
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: _notifSOS,
                  onChanged: (v) => setState(() => _notifSOS = v),
                  title: const Text("SOS"),
                  subtitle: const Text("Emergency button pressed"),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: _notifUnknown,
                  onChanged: (v) => setState(() => _notifUnknown = v),
                  title: const Text("Unknown face"),
                  subtitle: const Text("Unrecognized person detected"),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: _notifRecognized,
                  onChanged: (v) => setState(() => _notifRecognized = v),
                  title: const Text("Recognized"),
                  subtitle: const Text("When a known person is recognized"),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: _notifMedicine,
                  onChanged: (v) => setState(() => _notifMedicine = v),
                  title: const Text("Medicine"),
                  subtitle: const Text("Missed or time-to-take reminders"),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: _notifGeofence,
                  onChanged: (v) => setState(() => _notifGeofence = v),
                  title: const Text("Geofence"),
                  subtitle: const Text("Left/entered a designated area"),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: _notifBattery,
                  onChanged: (v) => setState(() => _notifBattery = v),
                  title: const Text("Battery low"),
                  subtitle: const Text("Device battery under 20%"),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // About / Danger zone
          Text(
            "About",
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text("TADHKER Connect"),
              subtitle: const Text("Version 0.1.0 (frontend)"),
              trailing: FilledButton(
                onPressed: () {
                  // Frontend-only sign out
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Signed out (dummy)")),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                ),
                child: const Text("Sign out"),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _pairNewDevice() {
    showDialog(
      context: context,
      builder: (ctx) {
        final idCtrl = TextEditingController(text: "GLASS-XXXX");
        final nameCtrl = TextEditingController();
        return AlertDialog(
          title: const Text("Pair new device"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: "Patient name",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: idCtrl,
                decoration: const InputDecoration(
                  labelText: "Device ID",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "This is a frontend-only placeholder — no scanning performed.",
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            FilledButton(
              onPressed: () {
                setState(() {
                  _bindings.add(
                    _DeviceBinding(
                      patientName: nameCtrl.text.isEmpty
                          ? "New Patient"
                          : nameCtrl.text,
                      deviceId: idCtrl.text,
                    ),
                  );
                });
                Navigator.pop(ctx);
              },
              child: const Text("Pair"),
            ),
          ],
        );
      },
    );
  }

  void _renameDevice(_DeviceBinding b) {
    final ctrl = TextEditingController(text: b.deviceId);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Rename for ${b.patientName}"),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: "Device ID",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () {
              setState(() => b.deviceId = ctrl.text);
              Navigator.pop(ctx);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _unpairDevice(_DeviceBinding b) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Unpair device"),
        content: Text("Unpair ${b.deviceId} from ${b.patientName}?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () {
              setState(() => _bindings.remove(b));
              Navigator.pop(ctx);
            },
            child: const Text("Unpair"),
          ),
        ],
      ),
    );
  }
}

class _DeviceBinding {
  final String patientName;
  String deviceId;
  _DeviceBinding({required this.patientName, required this.deviceId});
}
