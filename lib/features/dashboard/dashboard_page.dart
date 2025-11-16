import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/dashboard_tile.dart';
import '../../app_router.dart';
import '../../data/providers.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const caregiverName = "Aisha";

    final scheme = Theme.of(context).colorScheme;

    // Read live values from providers
    final activePatients = ref.watch(activePatientsCountProvider);
    final unreadAlerts = ref.watch(unreadAlertsCountProvider);
    final isDeviceConnected = ref.watch(deviceConnectedProvider);

    final tiles = [
      _TileSpec(
        "Patients",
        "View & manage profiles",
        Icons.people,
        Routes.patients,
      ),
      _TileSpec(
        "Reminders",
        "Medicine schedules",
        Icons.medication,
        Routes.reminders,
      ),
      _TileSpec("Map", "Track live location", Icons.map, Routes.map),
      _TileSpec(
        "Alerts",
        "Emergency & events",
        Icons.notifications,
        Routes.alerts,
        badge: unreadAlerts,
      ),
      _TileSpec(
        "AI Chat",
        "Assistant Q&A",
        Icons.chat_bubble_outline,
        Routes.chat,
      ),
      _TileSpec(
        "Settings",
        "Account & device",
        Icons.settings,
        Routes.settings,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text("TADHKER Connect"),
        actions: [
          IconButton(
            tooltip: isDeviceConnected
                ? 'Device connected'
                : 'Tap to connect a device',
            onPressed: () => context.go(Routes.bleDevices),
            icon: Icon(
              isDeviceConnected
                  ? Icons.bluetooth_connected
                  : Icons.bluetooth_disabled,
              color: Colors.white,
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final cross = w >= 1100 ? 4 : (w >= 720 ? 3 : 2);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Header card (white, no tint)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Caregiver Dashboard",
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Welcome back, $caregiverName",
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              isDeviceConnected
                                  ? Icons.bluetooth_connected
                                  : Icons.bluetooth_disabled,
                              size: 18,
                              color: isDeviceConnected
                                  ? scheme.primary
                                  : Colors.grey,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isDeviceConnected
                                  ? "Glasses connected"
                                  : "Glasses disconnected",
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: isDeviceConnected
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _statChip(
                              context,
                              icon: Icons.people_alt_rounded,
                              label: "Patients",
                              value: "$activePatients",
                              bg: const Color(0xFFEDEBFE),
                              fg: scheme.primary,
                            ),
                            _statChip(
                              context,
                              icon: Icons.notifications_active_outlined,
                              label: "Unread Alerts",
                              value: "$unreadAlerts",
                              bg: const Color(0xFFEDEBFE),
                              fg: scheme.primary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                GridView.builder(
                  itemCount: tiles.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cross,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemBuilder: (context, i) {
                    final t = tiles[i];
                    return DashboardTile(
                      title: t.title,
                      subtitle: t.subtitle,
                      icon: t.icon,
                      badgeCount: t.badge,
                      iconBg: const Color(0xFFEDEBFE),
                      onTap: () => context.go(t.route),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _statChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color bg,
    required Color fg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 8),
          Text(
            "$label: ",
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: fg),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: fg,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _TileSpec {
  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final int? badge;
  _TileSpec(this.title, this.subtitle, this.icon, this.route, {this.badge});
}
