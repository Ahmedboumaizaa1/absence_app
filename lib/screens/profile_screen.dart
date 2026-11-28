import 'package:flutter/material.dart';

import '../app.dart';
import '../data/store.dart';
import '../models/models.dart';
import 'widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final user = store.current!;
    final roleLabel = switch (user.role) {
      Role.student => 'Étudiant',
      Role.teacher => 'Enseignant',
      Role.director => 'Direction',
    };
    final roleColor = switch (user.role) {
      Role.student => Theme.of(context).colorScheme.primary,
      Role.teacher => Theme.of(context).colorScheme.secondary,
      Role.director => Theme.of(context).colorScheme.tertiary,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: AppContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    PersonAvatar(
                      name: user.name,
                      backgroundColor: roleColor.withValues(alpha: 0.14),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(demoEmailFor(user)),
                          const SizedBox(height: 8),
                          Pill(roleLabel, roleColor),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (user.role == Role.student) _StudentProfileDetails(user: user),
            if (user.role == Role.teacher)
              _TeacherProfileDetails(teacher: user),
            if (user.role == Role.director)
              _DirectorProfileDetails(store: store),
          ],
        ),
      ),
    );
  }
}

class _StudentProfileDetails extends StatelessWidget {
  const _StudentProfileDetails({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final stats = store.statsOf(store.recordsOfStudent(user.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Informations étudiantes'),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.groups_outlined),
                title: const Text('Classe'),
                subtitle: Text(store.classOfStudent(user) ?? 'Non renseignée'),
              ),
              ListTile(
                leading: const Icon(Icons.insights_outlined),
                title: const Text('Taux d’assiduité'),
                trailing: Pill(
                  '${(stats.rate * 100).round()} %',
                  Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Pour corriger votre nom, votre e-mail ou votre classe, contactez le service de scolarité.',
            ),
          ),
        ),
      ],
    );
  }
}

class _TeacherProfileDetails extends StatelessWidget {
  const _TeacherProfileDetails({required this.teacher});
  final AppUser teacher;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final courses = store.courses
        .where((course) => course.teacherId == teacher.id)
        .toList();
    final assignments = store.classroomsOf(teacher);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Mes matières'),
        Card(
          child: Column(
            children: [
              for (final course in courses)
                ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(course.name),
                  subtitle: Text(
                    assignments
                            .where((assignment) =>
                                assignment.courseId == course.id)
                            .map((assignment) =>
                                '${assignment.className} · ${assignment.room}')
                            .join('\n')
                            .isEmpty
                        ? 'Aucune classe renseignée'
                        : assignments
                            .where((assignment) =>
                                assignment.courseId == course.id)
                            .map((assignment) =>
                                '${assignment.className} · ${assignment.room}')
                            .join('\n'),
                  ),
                ),
              if (courses.isEmpty)
                const ListTile(title: Text('Aucune matière attribuée')),
            ],
          ),
        ),
        const SectionTitle('Mes classes et salles'),
        if (assignments.isEmpty)
          const EmptyState(
            icon: Icons.meeting_room_outlined,
            title: 'Aucune classe renseignée',
            message: 'Ajoutez un groupe et sa salle depuis votre profil.',
          ),
        for (final assignment in assignments)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor:
                    Theme.of(context).colorScheme.secondaryContainer,
                foregroundColor: Theme.of(context).colorScheme.secondary,
                child: const Icon(Icons.groups_rounded),
              ),
              title: Text(assignment.className),
              subtitle: Text(
                '${store.courses.firstWhere((course) => course.id == assignment.courseId).name} · ${assignment.room}',
              ),
            ),
          ),
        if (courses.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const ValueKey('add-teacher-classroom'),
                onPressed: () =>
                    _addClassroom(context, store, teacher, courses),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Ajouter une classe et une salle'),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _addClassroom(
    BuildContext context,
    AppStore store,
    AppUser teacher,
    List<Course> courses,
  ) async {
    final result = await showDialog<TeacherClassroom>(
      context: context,
      builder: (context) => _AddTeacherClassroomDialog(courses: courses),
    );
    if (result == null || !context.mounted) return;
    store.addTeacherClassroom(
      teacher,
      className: result.className,
      room: result.room,
      courseId: result.courseId,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Classe ajoutée à votre profil')),
    );
  }
}

class _AddTeacherClassroomDialog extends StatefulWidget {
  const _AddTeacherClassroomDialog({required this.courses});
  final List<Course> courses;

  @override
  State<_AddTeacherClassroomDialog> createState() =>
      _AddTeacherClassroomDialogState();
}

class _AddTeacherClassroomDialogState
    extends State<_AddTeacherClassroomDialog> {
  final _formKey = GlobalKey<FormState>();
  final _classController = TextEditingController();
  final _roomController = TextEditingController();
  late String _courseId = widget.courses.first.id;

  @override
  void dispose() {
    _classController.dispose();
    _roomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Ajouter une classe'),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _courseId,
                decoration: const InputDecoration(labelText: 'Matière'),
                items: [
                  for (final course in widget.courses)
                    DropdownMenuItem(
                      value: course.id,
                      child: Text(course.name),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _courseId = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('teacher-class-name'),
                controller: _classController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nom du groupe',
                  hintText: 'Ex. L1 Informatique · Groupe C',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Indiquez le nom du groupe.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('teacher-class-room'),
                controller: _roomController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Salle',
                  hintText: 'Ex. A203',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Indiquez la salle.'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              Navigator.pop(
                context,
                TeacherClassroom(
                  className: _classController.text.trim(),
                  room: _roomController.text.trim(),
                  courseId: _courseId,
                ),
              );
            },
            child: const Text('Ajouter'),
          ),
        ],
      );
}

class _DirectorProfileDetails extends StatelessWidget {
  const _DirectorProfileDetails({required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Vue établissement'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.groups_outlined),
                  title: const Text('Étudiants'),
                  trailing: Text('${store.students.length}'),
                ),
                ListTile(
                  leading: const Icon(Icons.school_outlined),
                  title: const Text('Enseignants'),
                  trailing: Text(
                    '${store.users.where((user) => user.role == Role.teacher).length}',
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('Paramètres de l’établissement'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _AlertThresholdEditor(store: store),
            ),
          ),
          const SectionTitle('Données locales'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.restart_alt),
              title: const Text('Réinitialiser les données de démonstration'),
              subtitle: const Text(
                'Efface les présences, réclamations, affectations et le journal.',
              ),
              trailing: FilledButton.tonal(
                key: const ValueKey('reset-demo-data'),
                onPressed: () => _confirmDemoReset(context, store),
                child: const Text('Réinitialiser'),
              ),
            ),
          ),
        ],
      );
}

Future<void> _confirmDemoReset(BuildContext context, AppStore store) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Réinitialiser les données de démonstration ?'),
      content: const Text(
        'Cette action effacera les données locales et restaurera les données initiales.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Confirmer'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  store.resetDemoData();
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Données de démonstration réinitialisées')),
  );
}

class _AlertThresholdEditor extends StatefulWidget {
  const _AlertThresholdEditor({required this.store});
  final AppStore store;

  @override
  State<_AlertThresholdEditor> createState() => _AlertThresholdEditorState();
}

class _AlertThresholdEditorState extends State<_AlertThresholdEditor> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.store.absenceAlertThreshold.toString(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final value = int.tryParse(_controller.text.trim());
    if (value == null || value < 0) {
      setState(() => _error = 'Saisissez un entier positif ou nul.');
      return;
    }
    widget.store.setAbsenceAlertThreshold(value);
    setState(() => _error = null);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Seuil d’alerte mis à jour')),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Seuil actuel : ${widget.store.absenceAlertThreshold} absence(s) non justifiée(s)',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('director-alert-threshold'),
            controller: _controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Seuil d’alerte',
              helperText: 'Entrez 0 ou un nombre entier positif.',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('save-director-alert-threshold'),
            onPressed: _save,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Enregistrer le seuil'),
          ),
        ],
      );
}
