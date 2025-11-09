import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app_router.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

class MapPage extends ConsumerStatefulWidget {
  const MapPage({super.key});

  @override
  ConsumerState<MapPage> createState() => _MapPageState();
}

enum _Filter { all, online, offline }

class _MapPatient {
  final String id;
  final String name;
  final bool online;
  final String locationText; // e.g., "Ajman, UAE"
  final String lastUpdated;  // e.g., "2 min ago"
  final Offset pos;          // pseudo-map position (0..1)

  _MapPatient({
    required this.id,
    required this.name,
    required this.online,
    required this.locationText,
    required this.lastUpdated,
    required this.pos,
  });
}

// Static pseudo-positions for demo map
const Map<String, Offset> _kPatientPositions = {
  "p1": Offset(0.25, 0.35),
  "p2": Offset(0.62, 0.55),
  "p3": Offset(0.78, 0.22),
};

class _MapPageState extends ConsumerState<MapPage> {
  _Filter _filter = _Filter.all;
  String _q = '';
  String? _selectedId;

  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Build map patients from central patientsProvider
    final patients = ref.watch(patientsProvider);
    final mapPatients = patients.map((p) {
      final pos = _kPatientPositions[p.id] ?? const Offset(0.5, 0.5);
      final isOnline = p.status == PatientStatus.active;
      return _MapPatient(
        id: p.id,
        name: p.name,
        online: isOnline,
        locationText: p.locationText,
        lastUpdated: p.lastSeen,
        pos: pos,
      );
    }).toList();

    final filtered = mapPatients.where((p) {
      final byFilter = switch (_filter) {
        _Filter.all => true,
        _Filter.online => p.online,
        _Filter.offline => !p.online,
      };
      final byText = _q.isEmpty ||
          p.name.toLowerCase().contains(_q.toLowerCase()) ||
          p.locationText.toLowerCase().contains(_q.toLowerCase());
      return byFilter && byText;
    }).toList();

    _MapPatient? selected;
    if (_selectedId != null && filtered.isNotEmpty) {
      selected = filtered.firstWhere(
        (p) => p.id == _selectedId,
        orElse: () => filtered.first,
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Live Location")),
      body: Column(
        children: [
          // Search + filters
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _q = v),
                    decoration: InputDecoration(
                      hintText: "Search by name or place…",
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SegmentedButton<_Filter>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: _Filter.all, label: Text('All')),
                    ButtonSegment(value: _Filter.online, label: Text('Online')),
                    ButtonSegment(value: _Filter.offline, label: Text('Offline')),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (s) => setState(() => _filter = s.first),
                ),
              ],
            ),
          ),

          // Map placeholder
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _MapPlaceholder(
              patients: filtered,
              selectedId: _selectedId,
              onTapMarker: (id) => setState(() => _selectedId = id),
            ),
          ),

          const SizedBox(height: 12),

          // Selected info + actions
          if (selected != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      CircleAvatar(child: Text(_initials(selected.name))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selected.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "${selected.locationText} — Updated ${selected.lastUpdated}",
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      // capture non-null inside the if block
                      FilledButton.icon(
                        onPressed: () {
                          final s = selected!; // safe here
                          context.go(Routes.patientDetail(s.id));
                        },
                        icon: const Icon(Icons.open_in_new),
                        label: const Text("Open"),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Tip: Tap a marker to see details.",
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),

          const SizedBox(height: 8),

          // List view of markers
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                child: ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final p = filtered[i];
                    return ListTile(
                      leading: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircleAvatar(
                            backgroundColor: p.online
                                ? Theme.of(context).colorScheme.primaryContainer
                                : Colors.grey.shade300,
                            child: Text(_initials(p.name)),
                          ),
                          Positioned(
                            right: -2,
                            bottom: -2,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: p.online ? Colors.green : Colors.grey,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      title: Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text("${p.locationText} • ${p.lastUpdated}"),
                      trailing: IconButton(
                        tooltip: "Center on map",
                        icon: const Icon(Icons.my_location),
                        onPressed: () => setState(() => _selectedId = p.id),
                      ),
                      onTap: () => setState(() => _selectedId = p.id),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: "refreshMap",
        onPressed: () {
          // Frontend-only: pretend to refresh
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Refreshed (dummy)")),
          );
        },
        icon: const Icon(Icons.refresh),
        label: const Text("Refresh"),
      ),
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

/// A simple, dependency-free map mock that renders a grid and tappable markers.
///
/// - `patients.pos` uses fractional coordinates (0..1, 0..1) relative to the box.
class _MapPlaceholder extends StatelessWidget {
  final List<_MapPatient> patients;
  final String? selectedId;
  final ValueChanged<String> onTapMarker;

  const _MapPlaceholder({
    required this.patients,
    required this.selectedId,
    required this.onTapMarker,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.blueGrey.shade50,
            border: Border.all(color: Colors.black12),
          ),
          child: LayoutBuilder(
            builder: (context, c) {
              return Stack(
                children: [
                  // Simple grid
                  CustomPaint(
                    size: Size(c.maxWidth, c.maxHeight),
                    painter: _GridPainter(),
                  ),
                  // Markers
                  for (final p in patients)
                    Positioned(
                      left: p.pos.dx * c.maxWidth - 16,
                      top: p.pos.dy * c.maxHeight - 16,
                      child: _Marker(
                        label: _shortName(p.name),
                        online: p.online,
                        selected: p.id == selectedId,
                        onTap: () => onTapMarker(p.id),
                        scheme: scheme,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String _shortName(String name) {
    final parts = name.split(' ');
    return parts.length >= 2
        ? "${parts.first} ${parts[1][0]}."
        : name;
  }
}

class _Marker extends StatelessWidget {
  final String label;
  final bool online;
  final bool selected;
  final VoidCallback onTap;
  final ColorScheme scheme;

  const _Marker({
    required this.label,
    required this.online,
    required this.selected,
    required this.onTap,
    required this.scheme,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? scheme.primary
        : (online ? scheme.primaryContainer : Colors.grey.shade300);
    final fg = selected
        ? scheme.onPrimary
        : (online ? scheme.onPrimaryContainer : Colors.black87);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
          border: selected ? Border.all(color: scheme.primary, width: 2) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.place, size: 16, color: fg),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: fg, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 6),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: online ? Colors.green : Colors.grey,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x11000000)
      ..style = PaintingStyle.stroke;

    const step = 32.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
