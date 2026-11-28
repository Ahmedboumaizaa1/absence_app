import 'package:flutter/material.dart';

import '../app.dart';
import '../core/format.dart';
import '../models/models.dart';
import 'widgets.dart';

class DirectorStudentsScreen extends StatefulWidget {
  const DirectorStudentsScreen({super.key});

  @override
  State<DirectorStudentsScreen> createState() => _DirectorStudentsScreenState();
}

class _DirectorStudentsScreenState extends State<DirectorStudentsScreen> {
  final _searchController = TextEditingController();
  bool _atRiskOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final allStudents = store.students;
    final threshold = store.absenceAlertThreshold;
    final atRiskCount = allStudents.where((student) {
      return store.statsOf(store.recordsOfStudent(student.id)).absent >=
          threshold;
    }).length;
    final query = _searchController.text.trim().toLowerCase();
    final students = allStudents.where((student) {
      final matchesName = student.name.toLowerCase().contains(query);
      final isAtRisk =
          store.statsOf(store.recordsOfStudent(student.id)).absent >= threshold;
      return matchesName && (!_atRiskOnly || isAtRisk);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF211A62), Color(0xFF5146D8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'VUE DIRECTION',
                      style: TextStyle(
                        color: Color(0xFFFFB6A3),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Répertoire étudiants',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$atRiskCount étudiant(s) au seuil d’alerte',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.groups_rounded,
                color: Color(0xFFFFB6A3),
                size: 42,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('director-student-search'),
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Rechercher un étudiant',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: FilterChip(
            selected: _atRiskOnly,
            avatar: Icon(
              _atRiskOnly ? Icons.warning_rounded : Icons.people_outline,
              size: 18,
            ),
            label: const Text('Afficher uniquement les étudiants à surveiller'),
            onSelected: (value) => setState(() => _atRiskOnly = value),
          ),
        ),
        const SectionTitle('Suivi individuel'),
        if (students.isEmpty)
          const EmptyState(
            icon: Icons.person_search_rounded,
            title: 'Aucun étudiant trouvé',
            message: 'Essayez un autre nom ou désactivez le filtre.',
          ),
        for (final student in students)
          _StudentDirectoryCard(
            student: student,
            atRisk: store.statsOf(store.recordsOfStudent(student.id)).absent >=
                threshold,
          ),
      ],
    );
  }
}

class _StudentDirectoryCard extends StatelessWidget {
  const _StudentDirectoryCard({
    required this.student,
    required this.atRisk,
  });

  final AppUser student;
  final bool atRisk;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final records = store.recordsOfStudent(student.id);
    final stats = store.statsOf(records);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: PersonAvatar(name: student.name),
        title: Text(
          student.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Row(
          children: [
            Expanded(
              child: Text(
                '${(stats.rate * 100).round()} % d’assiduité · ${stats.absent} absence(s)',
              ),
            ),
            Pill(
              atRisk ? 'À surveiller' : 'Dans le seuil',
              atRisk
                  ? statusColor(AttendanceStatus.absent)
                  : statusColor(AttendanceStatus.present),
            ),
          ],
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        children: [
          const Divider(),
          if (records.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Aucun historique pour le moment.'),
            ),
          for (final record in records.take(5))
            Builder(builder: (context) {
              final session = store.sessionById(record.sessionId);
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(session.course.name),
                subtitle: Text(dmy(session.start)),
                trailing: record.validated
                    ? StatusPill(record.status)
                    : Pill('${record.status.label} · à valider',
                        Theme.of(context).colorScheme.tertiary),
              );
            }),
          if (records.length > 5)
            Text(
              '+ ${records.length - 5} autre(s) séance(s) dans l’historique',
              style: Theme.of(context).textTheme.labelSmall,
            ),
        ],
      ),
    );
  }
}
