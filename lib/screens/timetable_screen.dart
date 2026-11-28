import 'package:flutter/material.dart';

import '../app.dart';
import '../core/format.dart';
import '../models/models.dart';
import 'session_screen.dart';
import 'widgets.dart';

/// Emploi du temps interactif : point d'entrée vers chaque séance.
class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  DateTime? _day;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final user = store.current!;
    final w = store.weekStart;
    final days = <DateTime>[
      for (final offset in [-7, 0])
        for (var d = 0; d < 5; d++) DateTime(w.year, w.month, w.day + offset + d),
    ];
    final today = DateTime.now();
    _day ??= days.firstWhere((d) => sameDay(d, today), orElse: () => days[5]);
    final sessions = store
        .sessionsOf(user)
        .where((s) => sameDay(s.start, _day!))
        .toList();
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        SizedBox(
          height: 78,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            itemCount: days.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final isSelected = sameDay(days[i], _day!);
              final isToday = sameDay(days[i], today);
              return ChoiceChip(
                showCheckmark: false,
                selected: isSelected,
                onSelected: (_) => setState(() => _day = days[i]),
                label: SizedBox(
                  width: 43,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        const ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim']
                            [days[i].weekday - 1],
                        style: TextStyle(
                          fontSize: 11,
                          color: isSelected
                              ? scheme.onPrimary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '${days[i].day}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isSelected ? scheme.onPrimary : null,
                        ),
                      ),
                    ],
                  ),
                ),
                side: isToday && !isSelected
                    ? BorderSide(color: scheme.primary, width: 1.5)
                    : null,
              );
            },
          ),
        ),
        Expanded(
          child: sessions.isEmpty
              ? const EmptyState(
                  icon: Icons.event_busy_rounded,
                  title: 'Aucune séance ce jour',
                  message: 'Sélectionnez un autre jour de la semaine.',
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  children: [for (final s in sessions) _SessionCard(s)],
                ),
        ),
      ],
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard(this.session);
  final Session session;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final user = store.current!;
    final s = session;

    Widget badge;
    if (user.role == Role.student) {
      final r = store.recordOf(s.id, user.id);
      if (r == null) {
        badge = Pill(s.end.isBefore(DateTime.now()) ? 'Non renseigné' : 'À venir',
            Colors.grey.shade700);
      } else if (!r.validated) {
        badge = Pill('${r.status.label} · à valider', Colors.blueGrey);
      } else {
        badge = StatusPill(r.status);
      }
    } else {
      final total = store.students.length;
      final done = store.students
          .where((st) => store.recordOf(s.id, st.id)?.validated == true)
          .length;
      badge = done == total
          ? Pill('Validée', Colors.green.shade700)
          : s.start.isAfter(DateTime.now())
              ? Pill('À venir', Colors.grey.shade700)
              : Pill('À valider', Colors.orange.shade800);
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => SessionScreen(sessionId: s.id))),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: 4,
                color: user.role == Role.student
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.tertiary,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 13),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(hm(s.start),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            )),
                    Text(hm(s.end),
                        style: Theme.of(context).textTheme.labelSmall),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.course.name,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          _SessionMeta(
                              icon: Icons.meeting_room_outlined, text: s.room),
                          _SessionMeta(
                            icon: Icons.person_outline_rounded,
                            text: store.userById(s.course.teacherId).name,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Align(alignment: Alignment.centerLeft, child: badge),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionMeta extends StatelessWidget {
  const _SessionMeta({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(text, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}
