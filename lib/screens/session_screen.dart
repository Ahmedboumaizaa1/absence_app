import 'package:flutter/material.dart';

import '../app.dart';
import '../core/format.dart';
import '../data/store.dart';
import '../models/models.dart';
import 'widgets.dart';

class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key, required this.sessionId});
  final String sessionId;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  Map<String, AttendanceStatus>? _draft;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final user = store.current!;
    final session = store.sessionById(widget.sessionId);
    final started = session.start.isBefore(DateTime.now());
    final validated = store.isSessionValidated(session);
    final header = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.menu_book_rounded,
                  color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(session.course.name,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      _SessionDetail(Icons.calendar_today_outlined,
                          '${dayLabel(session.start)} · ${hm(session.start)}–${hm(session.end)}'),
                      _SessionDetail(Icons.meeting_room_outlined, session.room),
                      _SessionDetail(
                        Icons.person_outline_rounded,
                        store.userById(session.course.teacherId).name,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    late final Widget content;
    switch (user.role) {
      case Role.student:
        content = _student(context, store, user, session, started);
      case Role.teacher:
        content = _teacher(context, store, session, started, validated);
      case Role.director:
        content = _readOnly(store, session);
    }
    final remaining = user.role == Role.teacher && started && !validated
        ? store.students.where((student) {
            final status = _draft?[student.id];
            return status == null || status == AttendanceStatus.unreported;
          }).length
        : 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Séance')),
      body: AppContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [header, content],
        ),
      ),
      bottomNavigationBar: user.role == Role.teacher && started && !validated
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Align(
                  alignment: Alignment.center,
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const ValueKey('validate-session-button'),
                        icon: const Icon(Icons.verified_rounded),
                        label: const Text('Valider la séance'),
                        onPressed: remaining > 0
                            ? null
                            : () {
                                store.saveSession(session, _draft!);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Séance validée'),
                                  ),
                                );
                                Navigator.pop(context);
                              },
                      ),
                    ),
                  ),
                ),
              ),
            )
          : user.role == Role.director && validated
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Align(
                      alignment: Alignment.center,
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            icon: const Icon(Icons.lock_open_rounded),
                            label: const Text('Rouvrir la séance'),
                            onPressed: () =>
                                _reopenSession(context, store, session),
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              : null,
    );
  }

  Widget _student(BuildContext context, AppStore store, AppUser me, Session s,
      bool started) {
    final record = store.recordOf(s.id, me.id);
    final claim = record == null ? null : store.claimOf(record.key);
    final locked = store.isSessionValidated(s) || record?.validated == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Mon statut'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (record == null)
                  const Text('Aucune présence enregistrée')
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      record.validated
                          ? StatusPill(record.status)
                          : Pill('${record.status.label} · à valider',
                              const Color(0xFF526477)),
                      Text(record.validated
                          ? 'Validé par l’enseignant'
                          : 'En attente de validation'),
                    ],
                  ),
                const SizedBox(height: 12),
                if (!started)
                  const Text('La séance n’a pas encore commencé.')
                else if (locked)
                  const Text('Statut validé : il ne peut plus être modifié.')
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Présent'),
                        onPressed: () {
                          final submitted =
                              store.selfDeclare(s, AttendanceStatus.present);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                submitted
                                    ? 'Présence envoyée à validation'
                                    : 'La séance est déjà validée',
                              ),
                            ),
                          );
                        },
                      ),
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('Absent'),
                        onPressed: () {
                          final submitted =
                              store.selfDeclare(s, AttendanceStatus.absent);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                submitted
                                    ? 'Absence envoyée à validation'
                                    : 'La séance est déjà validée',
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        if (record != null &&
            record.validated &&
            record.status == AttendanceStatus.absent) ...[
          const SizedBox(height: 4),
          if (claim == null)
            OutlinedButton.icon(
              icon: const Icon(Icons.report_problem_outlined),
              label: const Text('Contester cette absence'),
              onPressed: () async {
                final message = await askText(
                  context,
                  title: 'Contester une absence',
                  hint: 'Motif (certificat, erreur de saisie…)',
                  action: 'Envoyer',
                );
                if (message != null) {
                  store.submitClaim(record, message);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Réclamation déposée')),
                    );
                  }
                }
              },
            )
          else
            Pill('Réclamation : ${claimLabel(claim)}', claimColor(claim)),
        ],
      ],
    );
  }

  Widget _teacher(
    BuildContext context,
    AppStore store,
    Session session,
    bool started,
    bool validated,
  ) {
    if (!started) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: EmptyState(
          icon: Icons.lock_clock_outlined,
          title: 'Appel indisponible',
          message: 'La séance n’a pas encore commencé.',
        ),
      );
    }
    if (validated) {
      return _readOnly(
        store,
        session,
        title: 'Appel validé · lecture seule',
      );
    }

    final students = store.students;
    _draft ??= {
      for (final student in students)
        student.id: switch (store.recordOf(session.id, student.id)?.status) {
          null ||
          AttendanceStatus.justifiedAbsence =>
            AttendanceStatus.unreported,
          final status => status,
        },
    };
    final counts = {
      for (final status in AttendanceStatus.values)
        status: _draft!.values.where((value) => value == status).length,
    };
    final remaining = students.where((student) {
      final status = _draft![student.id];
      return status == null || status == AttendanceStatus.unreported;
    }).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Appel'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Pill('${counts[AttendanceStatus.present]} présents',
                statusColor(AttendanceStatus.present)),
            Pill('${counts[AttendanceStatus.late]} retards',
                statusColor(AttendanceStatus.late)),
            Pill('${counts[AttendanceStatus.absent]} absents',
                statusColor(AttendanceStatus.absent)),
            Pill('${counts[AttendanceStatus.unreported]} à renseigner',
                statusColor(AttendanceStatus.unreported)),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            remaining == 0
                ? 'Tous les statuts sont renseignés.'
                : '$remaining étudiant(s) restent à renseigner.',
            key: const ValueKey('attendance-unreported-count'),
            style: TextStyle(
              color: remaining == 0
                  ? Theme.of(context).colorScheme.onSurfaceVariant
                  : Theme.of(context).colorScheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            icon: const Icon(Icons.done_all_rounded),
            label: const Text('Tous présents'),
            onPressed: () => setState(() {
              for (final id in _draft!.keys) {
                _draft![id] = AttendanceStatus.present;
              }
            }),
          ),
        ),
        for (final student in students)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      PersonAvatar(name: student.name),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(student.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            if (_draft![student.id] ==
                                AttendanceStatus.unreported)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Pill(
                                  'Non renseigné',
                                  statusColor(AttendanceStatus.unreported),
                                ),
                              ),
                            if (store.recordOf(session.id, student.id)
                                case final record?
                                when record.selfDeclared && !record.validated)
                              Text('Auto-déclaré : ${record.status.label}',
                                  style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<AttendanceStatus>(
                      showSelectedIcon: false,
                      emptySelectionAllowed: true,
                      segments: const [
                        ButtonSegment(
                          value: AttendanceStatus.present,
                          label: Text('Présent'),
                          tooltip: 'Marquer présent',
                        ),
                        ButtonSegment(
                          value: AttendanceStatus.late,
                          label: Text('Retard'),
                          tooltip: 'Marquer en retard',
                        ),
                        ButtonSegment(
                          value: AttendanceStatus.absent,
                          label: Text('Absent'),
                          tooltip: 'Marquer absent',
                        ),
                      ],
                      selected:
                          _draft![student.id] == AttendanceStatus.unreported
                              ? const {}
                              : {_draft![student.id]!},
                      onSelectionChanged: (value) => setState(() {
                        _draft![student.id] = value.isEmpty
                            ? AttendanceStatus.unreported
                            : value.first;
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
      ],
    );
  }

  Future<void> _reopenSession(
    BuildContext context,
    AppStore store,
    Session session,
  ) async {
    final reason = await askText(
      context,
      title: 'Rouvrir la séance',
      hint: 'Motif de la réouverture (facultatif)',
      action: 'Rouvrir',
      allowEmpty: true,
    );
    if (reason == null || !context.mounted) return;
    store.reopenSession(session, reason: reason);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Séance rouverte pour correction')),
    );
  }

  Widget _readOnly(
    AppStore store,
    Session session, {
    String title = 'Présences (lecture seule)',
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(title),
          for (final student in store.students)
            Card(
              child: ListTile(
                leading: PersonAvatar(name: student.name),
                title: Text(student.name),
                trailing: Builder(builder: (_) {
                  final record = store.recordOf(session.id, student.id);
                  return record == null
                      ? const Text('Non renseigné')
                      : StatusPill(record.status);
                }),
              ),
            ),
        ],
      );
}

class _SessionDetail extends StatelessWidget {
  const _SessionDetail(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      );
}
