import 'package:flutter/material.dart';

import '../app.dart';
import '../models/models.dart';
import 'widgets.dart';

class StudentInsightsScreen extends StatelessWidget {
  const StudentInsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final student = store.current!;
    final records = store.recordsOfStudent(student.id);
    final stats = store.statsOf(records);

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
                      'VOTRE RYTHME',
                      style: TextStyle(
                        color: Color(0xFFFFB6A3),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Bilan par cours',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Repérez vos points forts et les cours à suivre.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: 70,
                height: 70,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: stats.rate,
                      strokeWidth: 6,
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      color: const Color(0xFFFFB6A3),
                    ),
                    Text(
                      '${(stats.rate * 100).round()}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
            child: Row(
              children: [
                _SummaryMetric(
                  label: 'Présences',
                  value: stats.present,
                  color: statusColor(AttendanceStatus.present),
                ),
                _SummaryMetric(
                  label: 'Retards',
                  value: stats.late,
                  color: statusColor(AttendanceStatus.late),
                ),
                _SummaryMetric(
                  label: 'Absences',
                  value: stats.absent,
                  color: statusColor(AttendanceStatus.absent),
                ),
                _SummaryMetric(
                  label: 'Justifiées',
                  value: stats.justified,
                  color: statusColor(AttendanceStatus.justifiedAbsence),
                ),
              ],
            ),
          ),
        ),
        const SectionTitle('Votre assiduité par cours'),
        for (final course in store.courses)
          _CourseInsightCard(
            course: course,
            records: records
                .where((record) =>
                    store.sessionById(record.sessionId).course.id == course.id)
                .toList(),
          ),
      ],
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      );
}

class _CourseInsightCard extends StatelessWidget {
  const _CourseInsightCard({
    required this.course,
    required this.records,
  });

  final Course course;
  final List<AttendanceRecord> records;

  @override
  Widget build(BuildContext context) {
    final stats = StoreScope.of(context).statsOf(records);
    final color = stats.rate >= 0.8
        ? statusColor(AttendanceStatus.present)
        : stats.rate >= 0.6
            ? statusColor(AttendanceStatus.late)
            : statusColor(AttendanceStatus.absent);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    course.name,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Pill('${(stats.rate * 100).round()} %', color),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: stats.rate,
                minHeight: 8,
                color: color,
                backgroundColor:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              stats.total == 0
                  ? 'Aucune présence validée pour le moment.'
                  : '${stats.present + stats.late} présences sur ${stats.total} séances validées',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
