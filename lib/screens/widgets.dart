import 'package:flutter/material.dart';

import '../models/models.dart';

class Pill extends StatelessWidget {
  const Pill(this.text, this.color, {super.key});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 26),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.w600)),
      );
}

Color statusColor(AttendanceStatus s) => switch (s) {
      AttendanceStatus.unreported => const Color(0xFF687386),
      AttendanceStatus.present => const Color(0xFF21834A),
      AttendanceStatus.late => const Color(0xFFB96812),
      AttendanceStatus.absent => const Color(0xFFC43D4E),
      AttendanceStatus.justifiedAbsence => const Color(0xFF087F88),
    };

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});
  final AttendanceStatus status;

  @override
  Widget build(BuildContext context) => Pill(status.label, statusColor(status));
}

String claimLabel(Claim c) {
  if (c.finalized) {
    return c.status == ClaimStatus.accepted
        ? 'Décision finale : acceptée'
        : 'Décision finale : rejetée';
  }
  return switch (c.status) {
    ClaimStatus.pending => 'En attente',
    ClaimStatus.accepted => 'Acceptée',
    ClaimStatus.rejected => 'Rejetée',
    ClaimStatus.escalated => 'Litige · directeur',
  };
}

Color claimColor(Claim c) => switch (c.status) {
      ClaimStatus.pending => const Color(0xFFB77900),
      ClaimStatus.accepted => const Color(0xFF21834A),
      ClaimStatus.rejected => const Color(0xFFC43D4E),
      ClaimStatus.escalated => const Color(0xFF7852A8),
    };

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
        child: Text(
          text,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      );
}

class AppContent extends StatelessWidget {
  const AppContent({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: padding ?? EdgeInsets.zero,
            child: child,
          ),
        ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
  });
  final IconData icon;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: scheme.primary.withValues(alpha: 0.72)),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (message != null) ...[
              const SizedBox(height: 4),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class PersonAvatar extends StatelessWidget {
  const PersonAvatar({super.key, required this.name, this.backgroundColor});
  final String name;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    return CircleAvatar(
      backgroundColor:
          backgroundColor ?? Theme.of(context).colorScheme.primaryContainer,
      foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
      child: Text(initials),
    );
  }
}

/// Boîte de dialogue de saisie. Retourne null si annulée, sinon le texte saisi.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String hint,
  required String action,
  bool allowEmpty = false,
}) {
  final ctrl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
              hintText: hint, border: const OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler')),
          FilledButton(
            onPressed: allowEmpty || ctrl.text.trim().isNotEmpty
                ? () => Navigator.pop(ctx, ctrl.text.trim())
                : null,
            child: Text(action),
          ),
        ],
      ),
    ),
  );
}
