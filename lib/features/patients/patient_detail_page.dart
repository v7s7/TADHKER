import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app_router.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

class PatientDetailPage extends ConsumerWidget {
  final String id;
  const PatientDetailPage({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patient = ref.watch(patientByIdProvider(id));
    final scheme = Theme.of(context).colorScheme;

    if (patient == null) {
      return Scaffold(
        appBar: AppBar(
          leading: const BackButton(),
          title: const Text("Patient"),
        ),
        body: const Center(child: Text("Patient not found")),
      );
    }

    final reminders = ref.watch(remindersForPatientProvider(id));
    final alerts = ref.watch(alertsForPatientProvider(id));
    final liveLocations = ref.watch(liveLocationsProvider);
    final deviceConnected = ref.watch(deviceConnectedProvider);

    // Live device location keyed by patient id (p1, p2, ...)
    GeoPointLite? deviceLocation = liveLocations[patient.id];

    final contacts = [
      ("Sara", "Daughter"),
      ("Omar", "Son"),
      ("Fatima", "Nurse"),
    ];

    // p1 is the glasses patient: show Active if deviceConnected == true
    final isActive = patient.id == 'p1'
        ? (deviceConnected || patient.status == PatientStatus.active)
        : patient.status == PatientStatus.active;

    final statusText = isActive ? "Active" : "Offline";
    final statusColor = isActive ? Colors.green : Colors.grey;

    return Scaffold(
      appBar: AppBar(leading: const BackButton(), title: Text(patient.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 34,
                    child: Text(
                      _initials(patient.name),
                      style: const TextStyle(fontSize: 20),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          patient.name,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            _StatusDot(color: statusColor),
                            const SizedBox(width: 6),
                            Text(statusText),
                            const SizedBox(width: 12),
                            const Icon(Icons.battery_std, size: 16),
                            const SizedBox(width: 4),
                            Text("${patient.battery}%"),
                            const SizedBox(width: 12),
                            const Icon(Icons.access_time, size: 16),
                            const SizedBox(width: 4),
                            Text(patient.lastSeen),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: () => _showSpeakDialog(context),
                              icon: const Icon(Icons.volume_up_outlined),
                              label: const Text("Send Voice Reminder"),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => context.go(Routes.reminders),
                              icon: const Icon(Icons.medication),
                              label: const Text("View Reminders"),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => context.go(Routes.map),
                              icon: const Icon(Icons.map_outlined),
                              label: const Text("Track Location"),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Contacts (people to remember)
          const _SectionHeader(title: "People to remember"),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in contacts)
                    Chip(
                      avatar: const CircleAvatar(
                        child: Icon(Icons.person, size: 16),
                      ),
                      label: Text("${c.$1} • ${c.$2}"),
                      onDeleted: () {}, // placeholder
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 18),
                    label: const Text("Add person"),
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Upcoming reminders
          const _SectionHeader(title: "Upcoming reminders"),
          const SizedBox(height: 8),
          Card(
            child: reminders.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text("No reminders configured."),
                  )
                : Column(
                    children: [
                      for (final r in reminders)
                        ListTile(
                          leading: const Icon(Icons.alarm),
                          title: Text(r.title),
                          subtitle: Text(r.schedule),
                          trailing: Switch(
                            value: r.enabled,
                            onChanged: (_) {
                              // You can wire this to RemindersNotifier later
                            },
                          ),
                        ),
                    ],
                  ),
          ),

          const SizedBox(height: 16),

          // Glasses (device) location
          const _SectionHeader(title: "Glasses location"),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    deviceLocation != null
                        ? "${patient.locationText}\n"
                              "Device: ${deviceLocation.lat.toStringAsFixed(5)}, "
                              "${deviceLocation.lng.toStringAsFixed(5)}"
                        : "${patient.locationText} — Updated ${patient.lastSeen}",
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 160,
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.black12),
                    ),
                    alignment: Alignment.center,
                    child: const Text("Map Placeholder"),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: () => context.go(Routes.map),
                        icon: const Icon(Icons.open_in_new),
                        label: const Text("Open map"),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.refresh),
                        label: const Text("Refresh"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Recent events (from alerts)
          const _SectionHeader(title: "Recent events"),
          const SizedBox(height: 8),
          Card(
            child: alerts.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text("No recent events."),
                  )
                : Column(
                    children: [
                      for (final e in alerts) ...[
                        ListTile(
                          leading: Icon(
                            _iconForAlertType(e.type),
                            color: scheme.primary,
                          ),
                          title: Text(e.title),
                          subtitle: Text(e.time),
                        ),
                        const Divider(height: 1),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  void _showSpeakDialog(BuildContext context) {
    final ctrl = TextEditingController(text: "This is Sara, your daughter.");
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Send voice reminder"),
        content: TextField(
          controller: ctrl,
          minLines: 1,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: "Type the message to speak…",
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
              // Frontend only: no-op
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Voice reminder sent (dummy)")),
              );
            },
            child: const Text("Send"),
          ),
        ],
      ),
    );
  }
}

// --- Helpers ---

String _initials(String name) {
  final parts = name.trim().split(RegExp(r"\s+"));
  if (parts.isEmpty) return "?";
  if (parts.length == 1) {
    return parts.first.substring(0, 1).toUpperCase();
  }
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
      .toUpperCase();
}

IconData _iconForAlertType(AlertType type) {
  switch (type) {
    case AlertType.sos:
      return Icons.sos_outlined;
    case AlertType.unknownFace:
      return Icons.camera_alt_outlined;
    case AlertType.recognized:
      return Icons.tag_faces_outlined;
    case AlertType.missedMedicine:
      return Icons.medication_outlined;
    case AlertType.geofence:
      return Icons.place_outlined;
    case AlertType.batteryLow:
      return Icons.battery_alert_outlined;
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _StatusDot extends StatelessWidget {
  final Color color;
  const _StatusDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(99),
      ),
    );
  }
}
