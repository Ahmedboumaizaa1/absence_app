import 'package:flutter/material.dart';

import '../app.dart';
import '../core/format.dart';
import '../data/store.dart';
import '../models/models.dart';
import 'widgets.dart';

/// Réclamations : l'enseignant statue en premier, le directeur tranche les litiges.
class ClaimsScreen extends StatelessWidget {
  const ClaimsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final user = store.current!;
    final claims = store.claimsFor(user);

    if (claims.isEmpty) {
      return const EmptyState(
        icon: Icons.inbox_outlined,
        title: 'Aucune réclamation',
        message: 'Les demandes apparaîtront ici.',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [for (final c in claims) _ClaimCard(c)],
    );
  }
}

class _ClaimCard extends StatelessWidget {
  const _ClaimCard(this.claim);
  final Claim claim;

  Future<void> _decide(
      BuildContext context, AppStore store, bool accept, bool isDirector) async {
    final note = await askText(context,
        title: accept ? 'Accepter la réclamation' : 'Rejeter la réclamation',
        hint: 'Commentaire (facultatif)',
        action: accept ? 'Accepter' : 'Rejeter',
        allowEmpty: true);
    if (note == null) return;
    if (isDirector) {
      store.directorDecide(claim, accept, note);
    } else {
      store.teacherDecide(claim, accept, note);
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isDirector
                ? 'Décision finale enregistrée'
                : accept
                    ? 'Réclamation acceptée'
                    : 'Réclamation rejetée',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final user = store.current!;
    final s = store.sessionById(claim.sessionId);
    final c = claim;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.userById(c.studentId).name,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Pill(claimLabel(c), claimColor(c)),
                ),
              ],
            ),
            Text('${s.course.name} · ${dayLabel(s.start)} ${hm(s.start)}',
                style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 8),
            Text('Motif : ${c.message}'),
            if (c.teacherNote != null) Text('Enseignant : ${c.teacherNote}'),
            if (c.directorNote != null) Text('Directeur : ${c.directorNote}'),
            const SizedBox(height: 18),
            _ClaimTimeline(claim: c),
            if (store.canDecide(c, user))
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _decide(
                          context, store, false, user.role == Role.director),
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('Rejeter'),
                    ),
                    FilledButton.icon(
                      onPressed: () => _decide(
                          context, store, true, user.role == Role.director),
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Accepter'),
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

class _ClaimTimeline extends StatelessWidget {
  const _ClaimTimeline({required this.claim});
  final Claim claim;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentStep = claim.finalized || claim.status == ClaimStatus.escalated
        ? 2
        : claim.status == ClaimStatus.pending
            ? 0
            : 1;
    const labels = ['Déposée', 'Enseignant', 'Directeur'];
    const icons = [
      Icons.send_rounded,
      Icons.rate_review_outlined,
      Icons.account_balance_outlined,
    ];

    return Row(
      children: [
        for (var index = 0; index < labels.length; index++) ...[
          Expanded(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: index <= currentStep
                      ? theme.colorScheme.primaryContainer
                      : theme.colorScheme.surfaceContainerHighest,
                  foregroundColor: index <= currentStep
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                  child: Icon(icons[index], size: 16),
                ),
                const SizedBox(height: 5),
                Text(
                  labels[index],
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: index == currentStep
                        ? FontWeight.w700
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          if (index < labels.length - 1)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 17),
                child: Divider(
                  thickness: 2,
                  color: index < currentStep
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outlineVariant,
                ),
              ),
            ),
        ],
      ],
    );
  }
}
