import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app_router.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

class PatientsPage extends ConsumerStatefulWidget {
  const PatientsPage({super.key});

  @override
  ConsumerState<PatientsPage> createState() => _PatientsPageState();
}

class _PatientsPageState extends ConsumerState<PatientsPage> {
  final _search = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final patients = ref.watch(patientsProvider);
    final deviceConnected = ref.watch(deviceConnectedProvider);

    final filtered = patients.where((p) {
      if (_q.isEmpty) return true;
      return p.name.toLowerCase().contains(_q.toLowerCase().trim());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.go(Routes.dashboard)),
        title: const Text("Patients"),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: "Search patients…",
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final p = filtered[i];

                // Online logic:
                // - p1 is "the glasses patient": online if deviceConnected OR already active
                // - others: online if their status == active
                final isOnline = p.id == 'p1'
                    ? (deviceConnected || p.status == PatientStatus.active)
                    : (p.status == PatientStatus.active);

                return _PatientTile(patient: p, isOnline: isOnline);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PatientTile extends StatelessWidget {
  final Patient patient;
  final bool isOnline;

  const _PatientTile({required this.patient, required this.isOnline});

  @override
  Widget build(BuildContext context) {
    final dotColor = isOnline ? Colors.green : Colors.grey;
    final statusText = isOnline ? "Active" : "Offline";

    return ListTile(
      leading: CircleAvatar(child: Text(_initials(patient.name))),
      title: Text(patient.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Row(
        children: [
          _StatusDot(color: dotColor),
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
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.go(Routes.patientDetail(patient.id)),
    );
  }

  String _initials(String s) {
    final parts = s.trim().split(RegExp(r"\s+"));
    if (parts.isEmpty) return "?";
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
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
