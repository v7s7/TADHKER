import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app_router.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

class AlertsPage extends ConsumerStatefulWidget {
  const AlertsPage({super.key});

  @override
  ConsumerState<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends ConsumerState<AlertsPage> {
  final _searchCtrl = TextEditingController();
  String _q = '';
  AlertType? _filter; // null = all
  bool _onlyUnread = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alerts = ref.watch(alertsProvider);

    final filtered = alerts.where((e) {
      final matchesType = _filter == null || e.type == _filter;
      final matchesUnread = !_onlyUnread || e.unread;
      final text = "${e.title} ${e.subtitle} ${e.patientName}".toLowerCase();
      final matchesSearch =
          _q.isEmpty || text.contains(_q.toLowerCase().trim());
      return matchesType && matchesUnread && matchesSearch;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.go(Routes.dashboard)),
        title: const Text("Recent Alerts"),
      ),
      body: Column(
        children: [
          // Search + unread toggle
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _q = v),
                    decoration: InputDecoration(
                      hintText: "Search alerts…",
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilterChip(
                  label: const Text("Unread"),
                  selected: _onlyUnread,
                  onSelected: (v) => setState(() => _onlyUnread = v),
                ),
              ],
            ),
          ),
          // Type filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                _TypeChip(
                  label: "All",
                  selected: _filter == null,
                  onTap: () => setState(() => _filter = null),
                ),
                const SizedBox(width: 8),
                _TypeChip(
                  label: "SOS",
                  icon: Icons.sos_outlined,
                  selected: _filter == AlertType.sos,
                  onTap: () => setState(() => _filter = AlertType.sos),
                ),
                const SizedBox(width: 8),
                _TypeChip(
                  label: "Unknown face",
                  icon: Icons.camera_alt_outlined,
                  selected: _filter == AlertType.unknownFace,
                  onTap: () => setState(() => _filter = AlertType.unknownFace),
                ),
                const SizedBox(width: 8),
                _TypeChip(
                  label: "Recognized",
                  icon: Icons.tag_faces_outlined,
                  selected: _filter == AlertType.recognized,
                  onTap: () => setState(() => _filter = AlertType.recognized),
                ),
                const SizedBox(width: 8),
                _TypeChip(
                  label: "Medicine",
                  icon: Icons.medication_outlined,
                  selected: _filter == AlertType.missedMedicine,
                  onTap: () =>
                      setState(() => _filter = AlertType.missedMedicine),
                ),
                const SizedBox(width: 8),
                _TypeChip(
                  label: "Geofence",
                  icon: Icons.place_outlined,
                  selected: _filter == AlertType.geofence,
                  onTap: () => setState(() => _filter = AlertType.geofence),
                ),
                const SizedBox(width: 8),
                _TypeChip(
                  label: "Battery",
                  icon: Icons.battery_alert_outlined,
                  selected: _filter == AlertType.batteryLow,
                  onTap: () => setState(() => _filter = AlertType.batteryLow),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // List
          Expanded(
            child: ListView.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final e = filtered[i];
                return ListTile(
                  leading: Stack(
                    children: [
                      CircleAvatar(
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.primaryContainer,
                        child: Icon(
                          _iconFor(e.type),
                          color: Theme.of(
                            context,
                          ).colorScheme.onPrimaryContainer,
                        ),
                      ),
                      if (e.unread)
                        Positioned(
                          right: -2,
                          top: -2,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: Colors.white, width: 1),
                            ),
                          ),
                        ),
                    ],
                  ),
                  title: Text(e.title),
                  subtitle: Text("${e.patientName} • ${e.subtitle}\n${e.time}"),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    tooltip: "Actions",
                    onSelected: (v) {
                      final notifier = ref.read(alertsProvider.notifier);
                      if (v == 'mark_read') notifier.markRead(e.id);
                      if (v == 'mark_unread') notifier.markUnread(e.id);
                      if (v == 'resolve') {
                        notifier.markRead(e.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Marked as resolved')),
                        );
                      }
                    },
                    itemBuilder: (ctx) => [
                      if (e.unread)
                        const PopupMenuItem(
                          value: 'mark_read',
                          child: Text('Mark as read'),
                        )
                      else
                        const PopupMenuItem(
                          value: 'mark_unread',
                          child: Text('Mark as unread'),
                        ),
                      const PopupMenuItem(
                        value: 'resolve',
                        child: Text('Mark resolved'),
                      ),
                    ],
                  ),
                  onTap: () => _showAlertDetails(context, ref, e),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showAlertDetails(BuildContext context, WidgetRef ref, AlertItem e) {
    // Try to find a matching patient by name (mock-free: just lookup, no seeding)
    final patients = ref.read(patientsProvider);
    Patient? target;
    for (final p in patients) {
      if (p.name == e.patientName) {
        target = p;
        break;
      }
    }

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_iconFor(e.type)),
                const SizedBox(width: 8),
                Text(
                  e.title,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text("${e.patientName} • ${e.subtitle}"),
            const SizedBox(height: 4),
            Text(e.time, style: Theme.of(ctx).textTheme.bodySmall),
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.done),
                  label: const Text("Close"),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () {
                    ref.read(alertsProvider.notifier).markRead(e.id);
                    Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.mark_email_read_outlined),
                  label: const Text("Mark read"),
                ),
                const SizedBox(width: 8),
                if (target != null)
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.go(Routes.patientDetail(target!.id));
                    },
                    icon: const Icon(Icons.person_outline),
                    label: const Text("View patient"),
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(AlertType t) {
    switch (t) {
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
}

class _TypeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  const _TypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onTap(),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 16), const SizedBox(width: 6)],
          Text(label),
        ],
      ),
    );
  }
}
