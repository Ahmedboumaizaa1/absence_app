import 'package:flutter/material.dart';

import '../app.dart';

import '../core/format.dart';
import '../models/models.dart';
import 'widgets.dart';

class StudentHistoryScreen extends StatelessWidget {
  const StudentHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final me = store.current!;
    final records = store.recordsOfStudent(me.id);
    final stats = store.statsOf(records);
    final theme = Theme.of(context);
    final rateColor = stats.rate >= 0.8
        ? statusColor(AttendanceStatus.present)
        : stats.rate >= 0.6
            ? statusColor(AttendanceStatus.late)
            : statusColor(AttendanceStatus.absent);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                SizedBox(
                  width: 88,
                  height: 88,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: stats.rate,
                        strokeWidth: 8,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        color: rateColor,
                        semanticsLabel: 'Taux de présence',
                      ),
                      Text(
                        '${(stats.rate * 100).round()}%',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Votre assiduité',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 14,
                        runSpacing: 8,
                        children: [
                          _Count('Présences', stats.present,
                              statusColor(AttendanceStatus.present)),
                          _Count('Retards', stats.late,
                              statusColor(AttendanceStatus.late)),
                          _Count('Absences', stats.absent,
                              statusColor(AttendanceStatus.absent)),
                          _Count('Justifiées', stats.justified,
                              statusColor(AttendanceStatus.justifiedAbsence)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (stats.absent >= store.absenceAlertThreshold)
          Card(
            color: theme.colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      color: theme.colorScheme.onErrorContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Attention : seuil de ${store.absenceAlertThreshold} absences non justifiées atteint.',
                      style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SectionTitle('Historique'),
        if (records.isEmpty)
          const EmptyState(
            icon: Icons.history_rounded,
            title: 'Aucun historique pour le moment',
          ),
        for (final r in records) _RecordTile(r),
      ],
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(children: [
        Text('$value',
            style: TextStyle(
                fontSize: 19, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ]);
}

class _RecordTile extends StatelessWidget {
  const _RecordTile(this.record);
  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.sessionById(record.sessionId);
    final claim = store.claimOf(record.key);

    Widget? action;
    if (record.validated &&
        record.status == AttendanceStatus.absent &&
        claim == null) {
      action = TextButton(
        onPressed: () async {
          final msg = await askText(context,
              title: 'Contester une absence',
              hint: 'Motif (certificat, erreur de saisie…)',
              action: 'Envoyer');
          if (msg != null) {
            store.submitClaim(record, msg);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Réclamation déposée')),
              );
            }
          }
        },
        child: const Text('Contester'),
      );
    } else if (claim != null &&
        claim.status == ClaimStatus.rejected &&
        !claim.finalized) {
      action = TextButton(
        onPressed: () {
          store.escalate(claim);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Réclamation transmise au directeur')),
          );
        },
        child: const Text('Escalader au directeur'),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(s.course.name,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              if (record.validated)
                StatusPill(record.status)
              else
                Pill('${record.status.label} · à valider',
                    const Color(0xFF526477)),
            ]),
            Text('${dayLabel(s.start)} · ${hm(s.start)}–${hm(s.end)}',
                style: const TextStyle(fontSize: 12)),
            if (claim != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Réclamation :', style: TextStyle(fontSize: 12)),
                    Pill(claimLabel(claim), claimColor(claim)),
                  ],
                ),
              ),
            if (action != null)
              Align(alignment: Alignment.centerRight, child: action),
          ],
        ),
      ),
    );
  }
}
