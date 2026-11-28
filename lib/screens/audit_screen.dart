import 'package:flutter/material.dart';

import '../app.dart';
import '../core/format.dart';
import '../models/models.dart';
import 'widgets.dart';

/// Journal directeur avec filtre par action et utilisateur.
class AuditScreen extends StatefulWidget {
  const AuditScreen({super.key});

  @override
  State<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends State<AuditScreen> {
  String? _selectedAction;
  String? _selectedActor;

  @override
  Widget build(BuildContext context) {
    final audit = StoreScope.of(context).audit;
    final entries = audit.toList()
      ..sort((left, right) => right.time.compareTo(left.time));
    final actions = entries.map((entry) => entry.action).toSet().toList()
      ..sort();
    final actors = entries.map((entry) => entry.actor).toSet().toList()..sort();
    final filteredEntries = entries.where((entry) {
      return (_selectedAction == null || entry.action == _selectedAction) &&
          (_selectedActor == null || entry.actor == _selectedActor);
    }).toList();

    final grouped = <String, List<AuditEntry>>{};
    for (final entry in filteredEntries) {
      grouped.putIfAbsent(dmy(entry.time), () => []).add(entry);
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String?>(
                  key: const ValueKey('audit-action-filter'),
                  initialValue: _selectedAction,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Filtrer par type d’action',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Toutes les actions'),
                    ),
                    for (final action in actions)
                      DropdownMenuItem<String?>(
                        value: action,
                        child: Text(action, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    _selectedAction = value;
                  }),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  key: const ValueKey('audit-actor-filter'),
                  initialValue: _selectedActor,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Filtrer par utilisateur',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Tous les utilisateurs'),
                    ),
                    for (final actor in actors)
                      DropdownMenuItem<String?>(
                        value: actor,
                        child: Text(actor, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    _selectedActor = value;
                  }),
                ),
                if (_selectedAction != null || _selectedActor != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => setState(() {
                        _selectedAction = null;
                        _selectedActor = null;
                      }),
                      icon: const Icon(Icons.filter_alt_off_rounded),
                      label: const Text('Effacer les filtres'),
                    ),
                  ),
                Text(
                  '${filteredEntries.length} action(s) · du plus récent au plus ancien',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ),
        if (filteredEntries.isEmpty)
          const EmptyState(
            icon: Icons.filter_alt_off_rounded,
            title: 'Aucune action correspondante',
            message: 'Modifiez ou effacez les filtres.',
          ),
        for (final group in grouped.entries) ...[
          SectionTitle(group.key),
          for (final entry in group.value) _AuditTile(entry: entry),
        ],
      ],
    );
  }
}

class _AuditTile extends StatelessWidget {
  const _AuditTile({required this.entry});
  final AuditEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = switch (entry.action) {
      'Connexion' => Icons.login_rounded,
      'Déconnexion' => Icons.logout_rounded,
      'Auto-déclaration' => Icons.touch_app_rounded,
      'Enregistrement de l’appel' || 'Correction' => Icons.edit_note_rounded,
      'Validation de séance' => Icons.verified_rounded,
      'Réclamation déposée' => Icons.send_rounded,
      'Réclamation rejetée' ||
      'Réclamation acceptée' =>
        Icons.rate_review_rounded,
      'Escalade au directeur' => Icons.escalator_warning_rounded,
      'Décision finale : acceptée' ||
      'Décision finale : rejetée' =>
        Icons.gavel_rounded,
      'Réouverture de séance' => Icons.lock_open_rounded,
      _ => Icons.history_rounded,
    };
    final role = switch (entry.actorRole) {
      Role.student => 'Étudiant',
      Role.teacher => 'Enseignant',
      Role.director => 'Directeur',
      null => 'Système',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: theme.colorScheme.primaryContainer,
              foregroundColor: theme.colorScheme.primary,
              child: Icon(icon, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${entry.action} · ${entry.actor} · $role',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${entry.entityType.label} · ${entry.entityLabel}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(entry.detail, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 5),
                  Text(
                    '${dmy(entry.time)} · ${hm(entry.time)}',
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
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
