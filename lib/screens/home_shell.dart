import 'package:flutter/material.dart';

import '../app.dart';
import '../models/models.dart';
import 'audit_screen.dart';
import 'assistant_screen.dart';
import 'claims_screen.dart';
import 'dashboard_screen.dart';
import 'director_students_screen.dart';
import 'profile_screen.dart';
import 'student_history_screen.dart';
import 'student_insights_screen.dart';
import 'teacher_overview_screen.dart';
import 'timetable_screen.dart';
import 'widgets.dart';

class _Tab {
  const _Tab(this.label, this.icon, this.page, {this.navLabel});
  final String label;
  final IconData icon;
  final Widget page;
  final String? navLabel;
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  List<_Tab> _tabs(Role role) => switch (role) {
        Role.student => const [
            _Tab('Emploi du temps', Icons.calendar_month, TimetableScreen()),
            _Tab('Mon assiduité', Icons.insights, StudentHistoryScreen()),
            _Tab('Bilan', Icons.auto_graph_rounded, StudentInsightsScreen()),
          ],
        Role.teacher => const [
            _Tab('Emploi du temps', Icons.calendar_month, TimetableScreen()),
            _Tab('Réclamations', Icons.mark_email_unread, ClaimsScreen()),
            _Tab('Mes cours', Icons.school_outlined, TeacherOverviewScreen()),
          ],
        Role.director => const [
            _Tab('Tableau de bord', Icons.dashboard, DashboardScreen(),
                navLabel: 'Vue'),
            _Tab('Emploi du temps', Icons.calendar_month, TimetableScreen(),
                navLabel: 'Planning'),
            _Tab('Litiges', Icons.gavel, ClaimsScreen()),
            _Tab('Journal', Icons.history, AuditScreen()),
            _Tab('Étudiants', Icons.people_alt_outlined,
                DirectorStudentsScreen()),
          ],
      };

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final user = store.current!;
    final tabs = _tabs(user.role);
    final tab = tabs[_index];

    final roleLabel = switch (user.role) {
      Role.student => 'Étudiant',
      Role.teacher => 'Enseignant',
      Role.director => 'Direction',
    };
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                Icons.graphic_eq_rounded,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'CAMPUS PULSE',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.15,
                        ),
                  ),
                  Text(tab.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(
                    '${user.name} · $roleLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Mon profil',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ProfileScreen(),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Assistant universitaire',
            icon: const Icon(Icons.auto_awesome_outlined),
            style: IconButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              foregroundColor: Theme.of(context).colorScheme.primary,
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AssistantScreen(role: user.role),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: store.logout,
          ),
        ],
      ),
      body: AppContent(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: KeyedSubtree(key: ValueKey(_index), child: tab.page),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final t in tabs)
            NavigationDestination(
              icon: Icon(t.icon),
              label: t.navLabel ?? t.label,
              tooltip: t.label,
            ),
        ],
      ),
    );
  }
}
