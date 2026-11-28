import 'package:absence_app/app.dart';
import 'package:absence_app/core/theme.dart';
import 'package:absence_app/data/local_app_repository.dart';
import 'package:absence_app/data/store.dart';
import 'package:absence_app/models/models.dart';
import 'package:absence_app/screens/audit_screen.dart';
import 'package:absence_app/screens/assistant_screen.dart';
import 'package:absence_app/screens/claims_screen.dart';
import 'package:absence_app/screens/home_shell.dart';
import 'package:absence_app/screens/profile_screen.dart';
import 'package:absence_app/screens/session_screen.dart';
import 'package:absence_app/screens/student_history_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('attendance rate is zero when there are no records', () {
    expect(const Stats(0, 0, 0).rate, 0);
  });

  test('demo roster has ten students, five teachers and unique emails', () {
    final store = AppStore();
    final students = store.users.where((user) => user.role == Role.student);
    final teachers = store.users.where((user) => user.role == Role.teacher);
    final emails = store.users.map(demoEmailFor).toSet();

    expect(students.length, 10);
    expect(teachers.length, 5);
    expect(store.users.where((user) => user.role == Role.director).length, 1);
    expect(emails.length, store.users.length);
    expect(store.courses.length, 5);
    expect(
      store.users.where((user) => user.role == Role.teacher).every((teacher) =>
          store.courses.any((course) => course.teacherId == teacher.id)),
      isTrue,
    );
  });

  test('audit entries identify the actor, target and status transition', () {
    final store = AppStore();
    final session = _addCurrentSession(store);
    final student = store.userById('s1');

    store.login(student);
    store.selfDeclare(session, AttendanceStatus.absent);
    final declaration = store.audit.last;
    expect(declaration.actor, student.name);
    expect(declaration.actorRole, Role.student);
    expect(declaration.entityType, AuditEntityType.attendance);
    expect(declaration.entityId, '${session.id}|${student.id}');
    expect(declaration.entityLabel, contains(student.name));
    expect(declaration.detail, 'Non renseigné → Absent');

    store.logout();
    expect(store.audit.last.action, 'Déconnexion');
    expect(store.audit.last.actorRole, Role.student);

    final teacher = store.userById('t1');
    final allPresent = {
      for (final attendee in store.students)
        attendee.id: AttendanceStatus.present,
    };
    store.login(teacher);
    store.saveSession(session, allPresent);
    expect(store.isSessionValidated(session), isTrue);
    expect(() => store.saveSession(session, allPresent), throwsStateError);
    expect(() => store.reopenSession(session), throwsStateError);

    store.login(student);
    expect(store.selfDeclare(session, AttendanceStatus.absent), isFalse);

    store.login(store.userById('d1'));
    store.reopenSession(session, reason: 'Correction horaire');
    expect(store.audit.last.action, 'Réouverture de séance');
    expect(store.audit.last.actorRole, Role.director);
    expect(store.audit.last.entityType, AuditEntityType.session);
    expect(
      store.audit.last.detail,
      'Validée → Rouverte · Motif : Correction horaire',
    );
    expect(store.isSessionValidated(session), isFalse);
    expect(store.recordOf(session.id, student.id)?.validated, isFalse);
  });

  test('an incomplete roll call cannot be saved', () {
    final store = AppStore();
    final session = _addCurrentSession(store);
    final teacher = store.userById('t1');
    store.login(teacher);
    final incomplete = {
      for (final student in store.students)
        student.id: AttendanceStatus.present,
    }..[store.students.first.id] = AttendanceStatus.unreported;

    expect(() => store.saveSession(session, incomplete), throwsStateError);
    expect(store.isSessionValidated(session), isFalse);
  });

  test('an accepted claim becomes a justified absence, not an absence', () {
    final store = AppStore();
    final session = _addCurrentSession(store);
    final student = store.userById('s1');
    final draft = {
      for (final attendee in store.students)
        attendee.id: AttendanceStatus.present,
    }..[student.id] = AttendanceStatus.absent;

    store.login(student);
    expect(store.selfDeclare(session, AttendanceStatus.absent), isTrue);
    store.login(store.userById('t1'));
    store.saveSession(session, draft);

    final record = store.recordOf(session.id, student.id)!;
    store.login(student);
    store.submitClaim(record, 'Certificat médical');
    store.login(store.userById('t1'));
    store.teacherDecide(store.claims.single, true, 'Justificatif reçu');

    final stats = store.statsOf([record]);
    expect(record.status, AttendanceStatus.justifiedAbsence);
    expect(stats.absent, 0);
    expect(stats.justified, 1);
    expect(stats.total, 0);
    expect(stats.rate, 0);
  });

  test('only director can change the non-justified absence threshold', () {
    final store = AppStore();
    store.login(store.userById('d1'));
    store.setAbsenceAlertThreshold(4);
    expect(store.absenceAlertThreshold, 4);
    expect(store.audit.last.action, 'Seuil d’alerte modifié');
    expect(store.audit.last.detail, '2 → 4 absences non justifiées');
    expect(store.audit.last.entityType, AuditEntityType.settings);
    expect(() => store.setAbsenceAlertThreshold(-1), throwsArgumentError);

    store.login(store.userById('t1'));
    expect(() => store.setAbsenceAlertThreshold(3), throwsStateError);
  });

  test('local repository restores attendance, claims, audit and settings',
      () async {
    final repository = _MemoryAppDataRepository();
    final store = await AppStore.load(repository);
    final session = _addCurrentSession(store);
    final student = store.userById('s1');
    final draft = {
      for (final attendee in store.students)
        attendee.id: AttendanceStatus.present,
    }..[student.id] = AttendanceStatus.absent;

    store.login(student);
    store.selfDeclare(session, AttendanceStatus.absent);
    store.login(store.userById('t1'));
    store.saveSession(session, draft);
    store.login(student);
    store.submitClaim(store.recordOf(session.id, student.id)!, 'Justificatif');
    store.login(store.userById('t1'));
    store.teacherDecide(store.claims.single, true, 'Acceptée');
    store.addTeacherClassroom(
      store.userById('t1'),
      className: 'Groupe persistant',
      room: 'A201',
      courseId: 'c1',
    );
    store.login(store.userById('d1'));
    store.setAbsenceAlertThreshold(4);
    await store.flushPersistence();

    final restored = await AppStore.load(repository);
    final restoredSession = restored.sessionById(session.id);
    expect(restored.absenceAlertThreshold, 4);
    expect(restored.isSessionValidated(restoredSession), isTrue);
    expect(
      restored.recordOf(session.id, student.id)?.status,
      AttendanceStatus.justifiedAbsence,
    );
    expect(restored.claims.single.status, ClaimStatus.accepted);
    expect(
      restored.classroomsOf(restored.userById('t1')).any(
            (classroom) => classroom.className == 'Groupe persistant',
          ),
      isTrue,
    );
    expect(
      restored.audit.map((entry) => entry.action),
      containsAll(
          ['Connexion', 'Réclamation acceptée', 'Seuil d’alerte modifié']),
    );
    expect(restored.current, isNull);
  });

  test('director reset restores demo data and default threshold', () {
    final store = AppStore();
    store.login(store.userById('d1'));
    store.setAbsenceAlertThreshold(5);
    store.resetDemoData();

    expect(store.current?.id, 'd1');
    expect(store.absenceAlertThreshold, 2);
    expect(store.claims, isEmpty);
    expect(
      store.audit.last.action,
      'Réinitialisation des données de démonstration',
    );
    expect(store.students, hasLength(10));
    expect(() {
      store.login(store.userById('t1'));
      store.resetDemoData();
    }, throwsStateError);
  });

  test('persistence errors are exposed and can be retried', () async {
    final repository = _MemoryAppDataRepository();
    final store = await AppStore.load(repository);
    repository.failure = StateError('Storage unavailable');

    store.login(store.userById('d1'));
    await store.flushPersistence();
    expect(store.persistenceError, contains('Storage unavailable'));

    repository.failure = null;
    store.retryPersistence();
    await store.flushPersistence();
    expect(store.persistenceError, isNull);
  });

  testWidgets('director can change threshold from profile settings',
      (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    final store = AppStore();
    store.login(store.userById('d1'));
    await _pump(tester, store, const ProfileScreen());

    expect(
      find.text('Seuil actuel : 2 absence(s) non justifiée(s)'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('director-alert-threshold')),
      '4',
    );
    await tester
        .tap(find.byKey(const ValueKey('save-director-alert-threshold')));
    await tester.pumpAndSettle();
    expect(store.absenceAlertThreshold, 4);
    expect(
      find.text('Seuil actuel : 4 absence(s) non justifiée(s)'),
      findsOneWidget,
    );
    expect(store.audit.last.action, 'Seuil d’alerte modifié');
    expect(tester.takeException(), isNull);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('director must confirm demo data reset', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    final store = AppStore();
    store.login(store.userById('d1'));
    await _pump(tester, store, const ProfileScreen());

    await tester.drag(find.byType(ListView).last, const Offset(0, -1200));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('reset-demo-data')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(store.audit.last.action, 'Connexion');

    await tester.tap(find.byKey(const ValueKey('reset-demo-data')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();
    expect(
      store.audit.last.action,
      'Réinitialisation des données de démonstration',
    );
    expect(store.absenceAlertThreshold, 2);
    expect(tester.takeException(), isNull);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('teacher call starts unreported and requires every status',
      (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    final store = AppStore();
    final session = _addCurrentSession(store);
    store.login(store.userById('t1'));
    await _pump(tester, store, SessionScreen(sessionId: session.id));

    expect(find.text('10 étudiant(s) restent à renseigner.'), findsOneWidget);
    expect(find.text('Non renseigné'), findsWidgets);
    expect(
      tester
          .widget<ButtonStyleButton>(
            find.byKey(const ValueKey('validate-session-button')),
          )
          .onPressed,
      isNull,
    );

    await tester.ensureVisible(find.text('Tous présents'));
    await tester.tap(find.text('Tous présents'));
    await tester.pumpAndSettle();
    expect(find.text('Tous les statuts sont renseignés.'), findsOneWidget);
    expect(
      tester
          .widget<ButtonStyleButton>(
            find.byKey(const ValueKey('validate-session-button')),
          )
          .onPressed,
      isNotNull,
    );
    expect(tester.takeException(), isNull);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('only director can reopen a validated session', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    final store = AppStore();
    final session = _addCurrentSession(store);
    final allPresent = {
      for (final student in store.students)
        student.id: AttendanceStatus.present,
    };

    store.login(store.userById('t1'));
    store.saveSession(session, allPresent);
    await _pump(tester, store, SessionScreen(sessionId: session.id));
    expect(find.text('Appel validé · lecture seule'), findsOneWidget);
    expect(find.byType(SegmentedButton<AttendanceStatus>), findsNothing);
    expect(find.byKey(const ValueKey('validate-session-button')), findsNothing);

    store.login(store.userById('d1'));
    await _pump(tester, store, SessionScreen(sessionId: session.id));
    expect(find.text('Rouvrir la séance'), findsOneWidget);
    await tester.tap(find.text('Rouvrir la séance'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Rouvrir'));
    await tester.pumpAndSettle();
    expect(store.isSessionValidated(session), isFalse);
    expect(store.audit.last.action, 'Réouverture de séance');

    store.login(store.userById('t1'));
    await _pump(tester, store, SessionScreen(sessionId: session.id));
    expect(find.text('Appel validé · lecture seule'), findsNothing);
    expect(find.byType(SegmentedButton<AttendanceStatus>), findsWidgets);
    expect(
        find.byKey(const ValueKey('validate-session-button')), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('login requires valid demo email and password', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const AbsenceApp());
    await tester.pumpAndSettle();

    expect(find.text('Connexion'), findsOneWidget);
    expect(find.byKey(const ValueKey('login-email')), findsOneWidget);
    expect(find.byKey(const ValueKey('login-password')), findsOneWidget);
    expect(find.byKey(const ValueKey('demo-account')), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'amine.gharbi@demo.assiduite.tn',
    );

    await tester.enterText(
        find.byKey(const ValueKey('login-password')), 'incorrect');
    await tester.ensureVisible(find.text('Se connecter'));
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('login-error')), findsOneWidget);
    expect(find.text('Emploi du temps'), findsNothing);

    await tester.enterText(
        find.byKey(const ValueKey('login-password')), 'demo123');
    await tester.ensureVisible(find.text('Se connecter'));
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.text('Emploi du temps'), findsWidgets);
    expect(tester.takeException(), isNull);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('university assistant answers in English, French and Tunisian',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const AssistantScreen(role: Role.student),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Assistant universitaire'), findsOneWidget);
    expect(find.text('How do I contest an absence?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'How do I register?');
    await tester.tap(find.byTooltip('Envoyer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Registration rules'), findsOneWidget);

    await tester.tap(find.text('Français'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextField), 'Comment contester une absence ?');
    await tester.tap(find.byTooltip('Envoyer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dans l’application'), findsOneWidget);

    await tester.tap(find.text('تونسي'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextField), 'Kifech n3amel inscription ?');
    await tester.tap(find.byTooltip('Envoyer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('شروط وآجال الترسيم'), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('assistant suggestions change for teacher and director',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    for (final (role, language, suggestion, answer) in [
      (
        Role.teacher,
        'English',
        'How do I validate a session?',
        'review the attendance entries',
      ),
      (
        Role.director,
        'English',
        'Where can I review the audit log?',
        'review the audit history',
      ),
      (
        Role.teacher,
        'تونسي',
        'Kifech nvalidi séance ?',
        'راجع الحضور',
      ),
      (
        Role.director,
        'Français',
        'Comment consulter les statistiques ?',
        'Ouvrez « Tableau de bord »',
      ),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: AssistantScreen(role: role),
        ),
      );
      await tester.pumpAndSettle();
      if (language != 'English') {
        await tester.tap(find.text(language));
        await tester.pumpAndSettle();
      }
      expect(find.text(suggestion), findsOneWidget);
      await tester.ensureVisible(find.text(suggestion));
      await tester.tap(find.text(suggestion));
      await tester.pumpAndSettle();
      expect(find.textContaining(answer), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('director can search, filter and expand student records',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const AbsenceApp());
    await tester.pumpAndSettle();

    await _signInAs(tester, 'M. Karray');
    await tester.tap(find.text('Étudiants').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('director-student-search')),
      'Amine',
    );
    await tester.pumpAndSettle();
    expect(find.text('Amine Gharbi'), findsOneWidget);
    expect(find.text('Sarra Mejri'), findsNothing);

    await tester.tap(find.byType(FilterChip));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(FilterChip));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Amine Gharbi'));
    await tester.pumpAndSettle();
    expect(find.text('Algorithmique'), findsWidgets);
    expect(tester.takeException(), isNull);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('director audit is newest-first and filterable', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    final store = AppStore()..audit.clear();
    store.audit.addAll([
      AuditEntry(
        time: DateTime(2026, 11, 24, 9),
        actor: 'Amine Gharbi',
        actorRole: Role.student,
        action: 'Auto-déclaration',
        entityType: AuditEntityType.attendance,
        entityId: 'se1|s1',
        entityLabel: 'Amine Gharbi · Algorithmique',
        detail: 'Non renseigné → Absent',
      ),
      AuditEntry(
        time: DateTime(2026, 11, 24, 10),
        actor: 'Mme Trabelsi',
        actorRole: Role.teacher,
        action: 'Validation de séance',
        entityType: AuditEntityType.session,
        entityId: 'se1',
        entityLabel: 'Algorithmique · Lun 08:00',
        detail: '10 étudiants enregistrés',
      ),
      AuditEntry(
        time: DateTime(2026, 11, 24, 11),
        actor: 'Amine Gharbi',
        actorRole: Role.student,
        action: 'Réclamation déposée',
        entityType: AuditEntityType.claim,
        entityId: 'cl1',
        entityLabel: 'Amine Gharbi · Algorithmique',
        detail: 'Motif : certificat médical',
      ),
    ]);
    store.current = store.userById('d1');
    await _pump(tester, store, const AuditScreen());

    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((widget) => widget.data ?? '')
        .toList();
    expect(
      texts.indexOf('Réclamation déposée · Amine Gharbi · Étudiant'),
      lessThan(texts.indexOf('Auto-déclaration · Amine Gharbi · Étudiant')),
    );

    await tester.tap(find.byKey(const ValueKey('audit-action-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auto-déclaration'));
    await tester.pumpAndSettle();
    expect(
      find.text('Auto-déclaration · Amine Gharbi · Étudiant'),
      findsOneWidget,
    );
    expect(
      find.text('Réclamation déposée · Amine Gharbi · Étudiant'),
      findsNothing,
    );

    await tester.tap(find.text('Effacer les filtres'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('audit-actor-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Amine Gharbi'));
    await tester.pumpAndSettle();
    expect(
      find.text('Auto-déclaration · Amine Gharbi · Étudiant'),
      findsOneWidget,
    );
    expect(
      find.text('Réclamation déposée · Amine Gharbi · Étudiant'),
      findsOneWidget,
    );
    expect(find.text('Validation de séance · Mme Trabelsi · Enseignant'),
        findsNothing);
    expect(tester.takeException(), isNull);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('each role has a profile and teachers can add classes',
      (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    final store = AppStore();

    store.login(store.userById('s1'));
    await _pump(tester, store, const ProfileScreen());
    expect(find.text('Informations étudiantes'), findsOneWidget);
    expect(find.text('L1 Informatique · Groupe A'), findsOneWidget);
    expect(find.text(demoEmailFor(store.current!)), findsOneWidget);
    expect(tester.takeException(), isNull);

    store.login(store.userById('t1'));
    await _pump(tester, store, const ProfileScreen());
    expect(find.text('Mes matières'), findsOneWidget);
    expect(find.text('Algorithmique'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('add-teacher-classroom')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('teacher-class-name')),
      'L1 Informatique · Groupe C',
    );
    await tester.enterText(
      find.byKey(const ValueKey('teacher-class-room')),
      'A203',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter'));
    await tester.pumpAndSettle();
    expect(find.text('L1 Informatique · Groupe C'), findsOneWidget);
    expect(find.textContaining('Algorithmique · A203'), findsOneWidget);
    expect(store.classroomsOf(store.current!).length, 2);
    expect(store.audit.last.action, 'Classe ajoutée au profil');
    expect(tester.takeException(), isNull);

    store.login(store.userById('d1'));
    await _pump(tester, store, const ProfileScreen());
    expect(find.text('Vue établissement'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('all roles and primary screens fit at responsive sizes',
      (tester) async {
    for (final size in [
      const Size(360, 800),
      const Size(768, 1024),
      const Size(1280, 800),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      for (final brightness in [Brightness.light, Brightness.dark]) {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        await tester.pumpWidget(const AbsenceApp());
        await tester.pumpAndSettle();
        expect(find.text('Assiduité'), findsOneWidget);
        expect(
          Theme.of(tester.element(find.text('Assiduité'))).brightness,
          brightness,
        );
        expect(tester.takeException(), isNull);

        await _signInAs(tester, 'Amine Gharbi');
        expect(find.text('Emploi du temps'), findsWidgets);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Mon assiduité').last);
        await tester.pumpAndSettle();
        expect(find.text('Historique'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Bilan').last);
        await tester.pumpAndSettle();
        expect(find.text('Votre assiduité par cours'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Se déconnecter'));
        await tester.pumpAndSettle();

        await _signInAs(tester, 'Mme Trabelsi');
        expect(find.text('Réclamations'), findsWidgets);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Réclamations').last);
        await tester.pumpAndSettle();
        expect(find.text('Aucune réclamation'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Mes cours').last);
        await tester.pumpAndSettle();
        expect(find.text('Votre activité'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Se déconnecter'));
        await tester.pumpAndSettle();

        await _signInAs(tester, 'M. Karray');
        expect(find.text('Tableau de bord'), findsWidgets);
        expect(tester.takeException(), isNull);
        for (final tab in ['Planning', 'Litiges', 'Journal', 'Étudiants']) {
          await tester.tap(find.text(tab).last);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        expect(find.text('Répertoire étudiants'), findsOneWidget);
        await tester.tap(find.byTooltip('Se déconnecter'));
        await tester.pumpAndSettle();
      }
    }

    tester.platformDispatcher.clearAllTestValues();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('student declaration, teacher validation, and claim lifecycle',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    final store = AppStore();
    store.login(store.userById('s1'));
    final session = _addCurrentSession(store);
    await _pump(tester, store, const HomeShell());

    await tester.tap(find.text('Séance de test'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Présent').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('à valider'), findsOneWidget);
    expect(store.recordOf(session.id, 's1')?.validated, isFalse);

    store.login(store.userById('t1'));
    expect(store.current?.role, Role.teacher);
    expect(session.start.isBefore(DateTime.now()), isTrue);
    await _pump(tester, store, SessionScreen(sessionId: session.id));
    expect(find.text('Appel indisponible'), findsNothing);
    await tester.ensureVisible(find.text('Tous présents'));
    await tester.tap(find.text('Tous présents'));
    await tester.pumpAndSettle();
    final firstRollCall = find
        .byWidgetPredicate(
          (widget) => widget is SegmentedButton<AttendanceStatus>,
          skipOffstage: false,
        )
        .first;
    tester
        .widget<SegmentedButton<AttendanceStatus>>(firstRollCall)
        .onSelectionChanged!({AttendanceStatus.absent});
    await tester.pumpAndSettle();
    await tester.tap(find.text('Valider la séance'));
    await tester.pumpAndSettle();
    final record = store.recordOf(session.id, 's1');
    expect(record?.status, AttendanceStatus.absent);
    expect(record?.validated, isTrue);

    store.login(store.userById('s1'));
    await _pump(tester, store, const StudentHistoryScreen());
    await tester.tap(find.text('Contester').first);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Présent au cours');
    await tester.pumpAndSettle();
    expect(find.text('Présent au cours'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Envoyer'),
          )
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Envoyer'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(store.claims.single.status, ClaimStatus.pending);

    store.login(store.userById('t1'));
    await _pump(tester, store, const ClaimsScreen());
    expect(tester.takeException(), isNull);
    expect(store.current?.role, Role.teacher);
    expect(store.claimsFor(store.current!).length, 1);
    expect(store.canDecide(store.claims.single, store.current!), isTrue);
    expect(find.text('Aucune réclamation'), findsNothing);
    expect(find.text('Rejeter'), findsOneWidget);
    await tester.tap(find.text('Rejeter').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rejeter').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(store.claims.single.status, ClaimStatus.rejected);

    store.login(store.userById('s1'));
    await _pump(tester, store, const StudentHistoryScreen());
    await tester.tap(find.text('Escalader au directeur'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(store.claims.single.status, ClaimStatus.escalated);

    store.login(store.userById('d1'));
    await _pump(tester, store, const ClaimsScreen());
    await tester.tap(find.text('Accepter').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accepter').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(store.claims.single.finalized, isTrue);

    await _pump(tester, store, const AuditScreen());
    expect(
        store.audit.map((entry) => entry.action),
        containsAll([
          'Auto-déclaration',
          'Correction',
          'Validation de séance',
          'Réclamation déposée',
          'Réclamation rejetée',
          'Escalade au directeur',
          'Décision finale : acceptée',
        ]));
    expect(find.textContaining('Décision finale : acceptée'), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Future<void> _pump(WidgetTester tester, AppStore store, Widget screen) async {
  await tester.pumpWidget(
    StoreScope(
      store: store,
      child: MaterialApp(
        key: UniqueKey(),
        theme: buildTheme(),
        darkTheme: buildDarkTheme(),
        themeMode: ThemeMode.system,
        home: Scaffold(body: screen),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _signInAs(WidgetTester tester, String name) async {
  final parts = name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9 ]'), '')
      .split(RegExp(r'\s+'));
  if (parts.first == 'm' || parts.first == 'mme') parts.removeAt(0);
  await tester.enterText(
    find.byKey(const ValueKey('login-email')),
    '${parts.join('.')}@demo.assiduite.tn',
  );
  await tester.enterText(
    find.byKey(const ValueKey('login-password')),
    'demo123',
  );
  await tester.ensureVisible(find.text('Se connecter'));
  await tester.tap(find.text('Se connecter'));
  await tester.pumpAndSettle();
}

Session _addCurrentSession(AppStore store) {
  const course = Course(
    id: 'test-course',
    name: 'Séance de test',
    teacherId: 't1',
  );
  store.courses.add(course);
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day);
  final session = Session(
    id: 'test-session',
    course: course,
    start: start,
    end: start.add(const Duration(hours: 1)),
    room: 'T101',
  );
  store.sessions.add(session);
  return session;
}

class _MemoryAppDataRepository implements AppDataRepository {
  Map<String, dynamic>? _value;
  Object? failure;

  @override
  Future<Map<String, dynamic>?> load() async => _value;

  @override
  Future<void> save(Map<String, dynamic> data) async {
    if (failure case final error?) throw error;
    _value = Map<String, dynamic>.from(data);
  }
}
