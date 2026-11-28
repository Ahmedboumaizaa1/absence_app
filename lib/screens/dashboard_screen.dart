import 'package:flutter/material.dart';

import '../app.dart';
import '../models/models.dart';
import 'widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final g = store.statsOf(store.allRecords);
    final threshold = store.absenceAlertThreshold;
    final pending =
        store.claims.where((c) => c.status == ClaimStatus.pending).length;
    final litiges = store.claims
        .where((c) => c.status == ClaimStatus.escalated && !c.finalized)
        .length;
    final atRisk = <AppUser, int>{};
    for (final st in store.students) {
      final a = store.statsOf(store.recordsOfStudent(st.id)).absent;
      if (a >= threshold) atRisk[st] = a;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _PulseHero(rate: g.rate),
        const SizedBox(height: 8),
        LayoutBuilder(builder: (context, constraints) {
          final width = (constraints.maxWidth - 12) / 2;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _Kpi(width, 'Taux de présence', '${(g.rate * 100).round()} %',
                  Icons.groups_rounded, statusColor(AttendanceStatus.present)),
              _Kpi(width, 'Absences', '${g.absent}', Icons.person_off_rounded,
                  statusColor(AttendanceStatus.absent)),
              _Kpi(
                  width,
                  'Absences justifiées',
                  '${g.justified}',
                  Icons.fact_check_outlined,
                  statusColor(AttendanceStatus.justifiedAbsence)),
              _Kpi(width, 'Retards', '${g.late}', Icons.schedule_rounded,
                  statusColor(AttendanceStatus.late)),
              _Kpi(width, 'Réclamations en attente', '$pending',
                  Icons.hourglass_top_rounded, const Color(0xFFB77900)),
              _Kpi(width, 'Litiges à trancher', '$litiges', Icons.gavel_rounded,
                  const Color(0xFF7852A8)),
            ],
          );
        }),
        const SectionTitle('Présence par cours'),
        for (final course in store.courses)
          Builder(builder: (context) {
            final st = store.statsOf(store.allRecords.where(
                (r) => store.sessionById(r.sessionId).course.id == course.id));
            final rateColor = st.rate >= 0.8
                ? statusColor(AttendanceStatus.present)
                : st.rate >= 0.6
                    ? statusColor(AttendanceStatus.late)
                    : statusColor(AttendanceStatus.absent);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(
                          course.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        '${(st.rate * 100).round()} %',
                        style: TextStyle(
                          color: rateColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: st.rate,
                        minHeight: 8,
                        color: rateColor,
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        semanticsLabel: 'Présence ${course.name}',
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        SectionTitle(
            'Étudiants à surveiller (≥ $threshold absences non justifiées)'),
        if (atRisk.isEmpty)
          const EmptyState(
            icon: Icons.verified_user_outlined,
            title: 'Aucun étudiant au-dessus du seuil.',
          ),
        for (final e in atRisk.entries)
          Card(
            child: ListTile(
              leading: PersonAvatar(
                name: e.key.name,
                backgroundColor: Theme.of(context).colorScheme.errorContainer,
              ),
              title: Text(e.key.name),
              subtitle: const Text('Étudiant à surveiller'),
              trailing: Pill(
                  '${e.value} absences', statusColor(AttendanceStatus.absent)),
            ),
          ),
      ],
    );
  }
}

class _PulseHero extends StatelessWidget {
  const _PulseHero({required this.rate});
  final double rate;

  @override
  Widget build(BuildContext context) => Container(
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
                  Text(
                    'LE POULS DU CAMPUS',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: const Color(0xFF79E5D4),
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.25,
                        ),
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    'Présence globale',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Vue d’ensemble des présences validées',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            SizedBox(
              width: 76,
              height: 76,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: rate,
                    strokeWidth: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.18),
                    color: const Color(0xFFFFB6A3),
                  ),
                  Text(
                    '${(rate * 100).round()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _Kpi extends StatelessWidget {
  const _Kpi(this.width, this.label, this.value, this.icon, this.color);
  final double width;
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: color, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                ),
              ],
            ),
          ),
        ),
      );
}
