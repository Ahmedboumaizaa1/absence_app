import 'package:flutter/material.dart';

import '../app.dart';
import '../core/format.dart';
import '../data/store.dart';
import '../models/models.dart';
import 'session_screen.dart';
import 'widgets.dart';

class TeacherOverviewScreen extends StatelessWidget {
  const TeacherOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final teacher = store.current!;
    final courses = store.courses
        .where((course) => course.teacherId == teacher.id)
        .toList();
    final sessions = store.sessionsOf(teacher);
    final now = DateTime.now();
    final toReview = sessions
        .where((session) =>
            session.start.isBefore(now) && !_isValidated(store, session))
        .toList();
    final pendingClaims = store
        .claimsFor(teacher)
        .where((claim) => claim.status == ClaimStatus.pending)
        .length;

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
                      'ESPACE ENSEIGNANT',
                      style: TextStyle(
                        color: Color(0xFFFFB6A3),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Votre activité',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${courses.length} cours · ${toReview.length} appel(s) à vérifier',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(
                  Icons.fact_check_rounded,
                  color: Color(0xFFFFB6A3),
                  size: 32,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _OverviewMetric(
                label: 'Appels à vérifier',
                value: '${toReview.length}',
                icon: Icons.pending_actions_rounded,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _OverviewMetric(
                label: 'Réclamations',
                value: '$pendingClaims',
                icon: Icons.mark_email_unread_outlined,
                color: Theme.of(context).colorScheme.tertiary,
              ),
            ),
          ],
        ),
        const SectionTitle('Mes cours'),
        for (final course in courses)
          _TeacherCourseCard(
            course: course,
            sessions: sessions
                .where((session) => session.course.id == course.id)
                .toList(),
          ),
        const SectionTitle('Appels à vérifier'),
        if (toReview.isEmpty)
          const EmptyState(
            icon: Icons.task_alt_rounded,
            title: 'Tout est à jour',
            message: 'Aucun appel passé ne nécessite votre validation.',
          ),
        for (final session in toReview)
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SessionScreen(sessionId: session.id),
                ),
              ),
              leading: CircleAvatar(
                backgroundColor:
                    Theme.of(context).colorScheme.secondaryContainer,
                foregroundColor: Theme.of(context).colorScheme.secondary,
                child: const Icon(Icons.fact_check_outlined),
              ),
              title: Text(session.course.name),
              subtitle:
                  Text('${dayLabel(session.start)} · ${hm(session.start)}'),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            ),
          ),
      ],
    );
  }

  bool _isValidated(AppStore store, Session session) =>
      store.students.isNotEmpty &&
      store.students.every(
        (student) => store.recordOf(session.id, student.id)?.validated == true,
      );
}

class _TeacherCourseCard extends StatelessWidget {
  const _TeacherCourseCard({
    required this.course,
    required this.sessions,
  });

  final Course course;
  final List<Session> sessions;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final completed = sessions.where((session) {
      return store.students.isNotEmpty &&
          store.students.every(
            (student) =>
                store.recordOf(session.id, student.id)?.validated == true,
          );
    }).length;
    final pendingClaims = store.claims
        .where((claim) =>
            claim.status == ClaimStatus.pending &&
            store.sessionById(claim.sessionId).course.id == course.id)
        .length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                Icons.menu_book_rounded,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.name,
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$completed/${sessions.length} séances validées · $pendingClaims réclamation(s) en attente',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewMetric extends StatelessWidget {
  const _OverviewMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Text(label, style: Theme.of(context).textTheme.labelSmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
