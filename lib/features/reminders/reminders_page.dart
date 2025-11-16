import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app_router.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

class RemindersPage extends ConsumerStatefulWidget {
  const RemindersPage({super.key});

  @override
  ConsumerState<RemindersPage> createState() => _RemindersPageState();
}

enum _RemType { time, context }

class _RemindersPageState extends ConsumerState<RemindersPage> {
  _RemType? _filter; // null = all
  final _searchCtrl = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Central data
    final reminders = ref.watch(remindersProvider); // List<Reminder>
    final patients = ref.watch(patientsProvider); // List<Patient>
    final patientMap = {for (final p in patients) p.id: p};

    final filtered = reminders.where((r) {
      final isContextual = r.isContextual;
      final type = isContextual ? _RemType.context : _RemType.time;
      final patientName = patientMap[r.patientId]?.name ?? '';

      final byType = _filter == null || _filter == type;
      final q = _q.toLowerCase().trim();
      final byText =
          q.isEmpty ||
          r.title.toLowerCase().contains(q) ||
          patientName.toLowerCase().contains(q);

      return byType && byText;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.go(Routes.dashboard)),
        title: const Text("Reminders"),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _onAddReminder,
        icon: const Icon(Icons.add),
        label: const Text("Add"),
      ),
      body: Column(
        children: [
          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: "Search by patient or title…",
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          // Filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                _FilterChip(
                  label: "All",
                  selected: _filter == null,
                  onSelected: () => setState(() => _filter = null),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: "Time-based",
                  icon: Icons.access_time,
                  selected: _filter == _RemType.time,
                  onSelected: () => setState(() => _filter = _RemType.time),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: "Contextual",
                  icon: Icons.tag_faces_outlined,
                  selected: _filter == _RemType.context,
                  onSelected: () => setState(() => _filter = _RemType.context),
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
                final r = filtered[i];
                final patientName =
                    patientMap[r.patientId]?.name ?? "Unknown patient";
                final type = r.isContextual ? _RemType.context : _RemType.time;

                return ListTile(
                  leading: CircleAvatar(child: Text(_initials(patientName))),
                  title: Text(r.title),
                  subtitle: Text("$patientName • ${r.schedule}"),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _TypeBadge(type: type),
                      const SizedBox(width: 12),
                      Switch(
                        value: r.enabled,
                        onChanged: (v) {
                          // Update via notifier
                          ref
                              .read(remindersProvider.notifier)
                              .toggleEnabled(r.id);
                        },
                      ),
                      IconButton(
                        tooltip: "Edit",
                        onPressed: () =>
                            _onEditReminder(context, r, patientName),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ],
                  ),
                  onTap: () => _onEditReminder(context, r, patientName),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _onAddReminder() {
    // Frontend-only placeholder
    showDialog(
      context: context,
      builder: (ctx) => const AlertDialog(
        title: Text("Add reminder"),
        content: Text("This is a placeholder dialog (frontend only)."),
      ),
    );
  }

  void _onEditReminder(BuildContext ctx, Reminder r, String patientName) {
    // Frontend-only placeholder
    showModalBottomSheet(
      context: ctx,
      showDragHandle: true,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Edit reminder",
              style: Theme.of(
                sheetCtx,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(r.title),
            const SizedBox(height: 4),
            Text(
              "$patientName • ${r.schedule}",
              style: Theme.of(sheetCtx).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text("Enabled"),
                const Spacer(),
                Switch(
                  value: r.enabled,
                  onChanged: (v) {
                    ref.read(remindersProvider.notifier).toggleEnabled(r.id);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => Navigator.pop(sheetCtx),
              icon: const Icon(Icons.check),
              label: const Text("Done"),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final IconData? icon;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 16), const SizedBox(width: 6)],
          Text(label),
        ],
      ),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  final _RemType type;
  const _TypeBadge({required this.type});

  @override
  Widget build(BuildContext context) {
    final isTime = type == _RemType.time;
    final color = isTime
        ? Theme.of(context).colorScheme.primaryContainer
        : Theme.of(context).colorScheme.secondaryContainer;
    final textColor = isTime
        ? Theme.of(context).colorScheme.onPrimaryContainer
        : Theme.of(context).colorScheme.onSecondaryContainer;
    final label = isTime ? "Time" : "Context";

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: textColor),
      ),
    );
  }
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r"\s+"));
  if (parts.isEmpty) return "?";
  if (parts.length == 1) {
    return parts.first.substring(0, 1).toUpperCase();
  }
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
      .toUpperCase();
}
