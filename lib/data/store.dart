import 'package:flutter/foundation.dart';

import '../core/format.dart';
import '../models/models.dart';
import 'local_app_repository.dart';

/// État unique de l'application (données de démonstration en mémoire).
/// Remplaçable plus tard par une API / Firebase sans toucher aux écrans.
class AppStore extends ChangeNotifier {
  AppStore() : _repository = null {
    _seed();
  }

  AppStore._withRepository(this._repository) {
    _seed();
  }

  final AppDataRepository? _repository;
  Future<void> _pendingPersistence = Future<void>.value();
  Object? _persistenceError;

  static Future<AppStore> load(AppDataRepository repository) async {
    final storedData = await repository.load();
    final store = AppStore._withRepository(repository);
    if (storedData == null) {
      await repository.save(store._snapshot());
    } else {
      store._restore(storedData);
    }
    return store;
  }

  /// Règle de l'établissement : alerte à partir de N absences.
  int _absenceAlertThreshold = 2;

  AppUser? current;
  final List<AppUser> users = [];
  final List<Course> courses = [];
  final List<Session> sessions = [];
  final List<Claim> claims = [];
  final List<AuditEntry> audit = [];
  final Map<String, AttendanceRecord> _records = {};
  final Map<String, String> _studentClasses = {};
  final Map<String, List<TeacherClassroom>> _teacherClassrooms = {};
  final Map<String, bool> _validatedSessions = {};
  late DateTime weekStart;

  // ---------- Authentification (démo) ----------
  void login(AppUser u) {
    current = u;
    _log(
      u,
      'Connexion',
      _roleName(u.role),
      entityType: AuditEntityType.authentication,
      entityId: u.id,
      entityLabel: u.name,
    );
    notifyListeners();
    _persistIfNeeded();
  }

  void logout() {
    final user = current;
    if (user != null) {
      _log(
        user,
        'Déconnexion',
        'Session fermée',
        entityType: AuditEntityType.authentication,
        entityId: user.id,
        entityLabel: user.name,
      );
    }
    current = null;
    notifyListeners();
    _persistIfNeeded();
  }

  // ---------- Lecture ----------
  AppUser userById(String id) => users.firstWhere((u) => u.id == id);
  Session sessionById(String id) => sessions.firstWhere((s) => s.id == id);
  List<AppUser> get students =>
      users.where((u) => u.role == Role.student).toList();
  Iterable<AttendanceRecord> get allRecords => _records.values;
  bool isSessionValidated(Session session) =>
      _validatedSessions[session.id] ?? false;
  int get absenceAlertThreshold => _absenceAlertThreshold;
  String? get persistenceError => _persistenceError?.toString();
  String? classOfStudent(AppUser student) => _studentClasses[student.id];
  List<TeacherClassroom> classroomsOf(AppUser teacher) =>
      List.unmodifiable(_teacherClassrooms[teacher.id] ?? const []);

  List<Session> sessionsOf(AppUser u) => sessions
      .where((s) => u.role != Role.teacher || s.course.teacherId == u.id)
      .toList()
    ..sort((a, b) => a.start.compareTo(b.start));

  void addTeacherClassroom(
    AppUser teacher, {
    required String className,
    required String room,
    required String courseId,
  }) {
    if (teacher.role != Role.teacher) {
      throw ArgumentError.value(
          teacher.role, 'teacher.role', 'Must be a teacher');
    }
    final normalizedClassName = className.trim();
    final normalizedRoom = room.trim();
    if (normalizedClassName.isEmpty || normalizedRoom.isEmpty) {
      throw ArgumentError('Class and room are required.');
    }
    final course = courses.firstWhere(
      (course) => course.id == courseId && course.teacherId == teacher.id,
      orElse: () => throw ArgumentError.value(
        courseId,
        'courseId',
        'Course is not assigned to this teacher.',
      ),
    );
    final assignment = TeacherClassroom(
      className: normalizedClassName,
      room: normalizedRoom,
      courseId: course.id,
    );
    _teacherClassrooms.putIfAbsent(teacher.id, () => []).add(assignment);
    _log(
      teacher,
      'Classe ajoutée au profil',
      'Affectation créée',
      entityType: AuditEntityType.teacherClassroom,
      entityId:
          '${teacher.id}|${course.id}|$normalizedClassName|$normalizedRoom',
      entityLabel: '$normalizedClassName · $normalizedRoom · ${course.name}',
    );
    notifyListeners();
    _persistIfNeeded();
  }

  AttendanceRecord? recordOf(String sessionId, String studentId) =>
      _records['$sessionId|$studentId'];

  List<AttendanceRecord> recordsOfStudent(String studentId) =>
      _records.values.where((r) => r.studentId == studentId).toList()
        ..sort((a, b) => sessionById(b.sessionId)
            .start
            .compareTo(sessionById(a.sessionId).start));

  Claim? claimOf(String recordKey) {
    for (final c in claims.reversed) {
      if (c.recordKey == recordKey) return c;
    }
    return null;
  }

  List<Claim> claimsFor(AppUser u) {
    final list = claims.where((c) {
      if (u.role == Role.student) return c.studentId == u.id;
      if (u.role == Role.teacher) {
        return sessionById(c.sessionId).course.teacherId == u.id;
      }
      return true;
    }).toList();
    list.sort((a, b) {
      final pa = canDecide(a, u) ? 0 : 1;
      final pb = canDecide(b, u) ? 0 : 1;
      return pa != pb ? pa.compareTo(pb) : b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  bool canDecide(Claim c, AppUser u) =>
      (u.role == Role.teacher && c.status == ClaimStatus.pending) ||
      (u.role == Role.director &&
          c.status == ClaimStatus.escalated &&
          !c.finalized);

  Stats statsOf(Iterable<AttendanceRecord> records) {
    var p = 0, l = 0, a = 0, justified = 0;
    for (final r in records.where((r) => r.validated)) {
      switch (r.status) {
        case AttendanceStatus.unreported:
          break;
        case AttendanceStatus.present:
          p++;
        case AttendanceStatus.late:
          l++;
        case AttendanceStatus.absent:
          a++;
        case AttendanceStatus.justifiedAbsence:
          justified++;
      }
    }
    return Stats(p, l, a, justified: justified);
  }

  Future<void> flushPersistence() => _pendingPersistence;

  void retryPersistence() => _persistIfNeeded();

  void resetDemoData() {
    final actor = current;
    if (actor == null || actor.role != Role.director) {
      throw StateError('Only the director can reset demo data.');
    }
    users.clear();
    courses.clear();
    sessions.clear();
    claims.clear();
    audit.clear();
    _records.clear();
    _studentClasses.clear();
    _teacherClassrooms.clear();
    _validatedSessions.clear();
    _absenceAlertThreshold = 2;
    _seed();
    _log(
      actor,
      'Réinitialisation des données de démonstration',
      'Données locales réinitialisées',
      entityType: AuditEntityType.system,
      entityId: 'demo-data',
      entityLabel: 'Données de démonstration',
    );
    notifyListeners();
    _persistIfNeeded();
  }

  void setAbsenceAlertThreshold(int value) {
    final actor = current;
    if (actor == null || actor.role != Role.director) {
      throw StateError('Only the director can change the alert threshold.');
    }
    if (value < 0) {
      throw ArgumentError.value(
          value, 'value', 'Threshold must be non-negative.');
    }
    final oldValue = _absenceAlertThreshold;
    if (oldValue == value) return;
    _absenceAlertThreshold = value;
    _log(
      actor,
      'Seuil d’alerte modifié',
      '$oldValue → $value absences non justifiées',
      entityType: AuditEntityType.settings,
      entityId: 'absenceAlertThreshold',
      entityLabel: 'Seuil d’alerte',
    );
    notifyListeners();
    _persistIfNeeded();
  }

  // ---------- Présences ----------
  /// L'étudiant déclare sa présence/absence ; en attente de validation enseignant.
  bool selfDeclare(Session s, AttendanceStatus st) {
    final me = current!;
    if (me.role != Role.student) {
      throw StateError('Only students can self-declare attendance.');
    }
    final old = recordOf(s.id, me.id);
    if (isSessionValidated(s) || old?.validated == true) return false;
    if (st != AttendanceStatus.present && st != AttendanceStatus.absent) {
      throw ArgumentError.value(
        st,
        'status',
        'Students can declare present or absent only.',
      );
    }
    final oldStatus = old?.status.label ?? 'Non renseigné';
    _records['${s.id}|${me.id}'] = AttendanceRecord(
      sessionId: s.id,
      studentId: me.id,
      status: st,
      selfDeclared: true,
      validated: false,
      updatedAt: DateTime.now(),
    );
    _log(
      me,
      'Auto-déclaration',
      '$oldStatus → ${st.label}',
      entityType: AuditEntityType.attendance,
      entityId: '${s.id}|${me.id}',
      entityLabel: '${me.name} · ${_sessionInfo(s)}',
    );
    notifyListeners();
    _persistIfNeeded();
    return true;
  }

  /// L'enseignant corrige et valide l'ensemble de la séance.
  void saveSession(Session s, Map<String, AttendanceStatus> draft) {
    final t = current!;
    if (t.role != Role.teacher || s.course.teacherId != t.id) {
      throw StateError('Only the assigned teacher can validate this session.');
    }
    if (isSessionValidated(s)) {
      throw StateError('This session is already validated.');
    }
    const teacherStatuses = {
      AttendanceStatus.present,
      AttendanceStatus.late,
      AttendanceStatus.absent,
    };
    if (students.any(
      (student) => !teacherStatuses.contains(draft[student.id]),
    )) {
      throw StateError('Every student needs an explicit attendance status.');
    }
    final studentIds = students.map((student) => student.id).toSet();
    if (draft.keys.any((studentId) => !studentIds.contains(studentId))) {
      throw ArgumentError('The attendance draft contains an unknown student.');
    }
    var corrections = 0;
    draft.forEach((studentId, st) {
      final old = recordOf(s.id, studentId);
      if (old == null || old.status != st) {
        _log(
          t,
          old == null ? 'Enregistrement de l’appel' : 'Correction',
          '${old?.status.label ?? 'Non renseigné'} → ${st.label}',
          entityType: AuditEntityType.attendance,
          entityId: '${s.id}|$studentId',
          entityLabel: '${userById(studentId).name} · ${_sessionInfo(s)}',
        );
      }
      if (old != null && old.status != st) {
        corrections++;
      }
      _records['${s.id}|$studentId'] = AttendanceRecord(
        sessionId: s.id,
        studentId: studentId,
        status: st,
        selfDeclared: old?.selfDeclared ?? false,
        validated: true,
        updatedAt: DateTime.now(),
      );
    });
    _validatedSessions[s.id] = true;
    _log(
      t,
      'Validation de séance',
      '${draft.length} étudiants enregistrés, $corrections correction(s)',
      entityType: AuditEntityType.session,
      entityId: s.id,
      entityLabel: _sessionInfo(s),
    );
    notifyListeners();
    _persistIfNeeded();
  }

  // ---------- Réclamations ----------
  void submitClaim(AttendanceRecord r, String message) {
    final me = current!;
    final claim = Claim(
      id: 'cl${claims.length + 1}',
      sessionId: r.sessionId,
      studentId: r.studentId,
      message: message,
      createdAt: DateTime.now(),
    );
    claims.add(claim);
    _log(
      me,
      'Réclamation déposée',
      'Motif : $message',
      entityType: AuditEntityType.claim,
      entityId: claim.id,
      entityLabel: _claimInfo(claim),
    );
    notifyListeners();
    _persistIfNeeded();
  }

  void teacherDecide(Claim c, bool accept, String note) {
    final oldStatus = _claimStatusName(c.status);
    c.status = accept ? ClaimStatus.accepted : ClaimStatus.rejected;
    c.teacherNote = note.isEmpty ? null : note;
    _log(
      current!,
      accept ? 'Réclamation acceptée' : 'Réclamation rejetée',
      '$oldStatus → ${_claimStatusName(c.status)}',
      entityType: AuditEntityType.claim,
      entityId: c.id,
      entityLabel: _claimInfo(c),
    );
    if (accept) _applyAccepted(c);
    notifyListeners();
    _persistIfNeeded();
  }

  void escalate(Claim c) {
    final oldStatus = _claimStatusName(c.status);
    c.status = ClaimStatus.escalated;
    _log(
      current!,
      'Escalade au directeur',
      '$oldStatus → ${_claimStatusName(c.status)}',
      entityType: AuditEntityType.claim,
      entityId: c.id,
      entityLabel: _claimInfo(c),
    );
    notifyListeners();
    _persistIfNeeded();
  }

  void directorDecide(Claim c, bool accept, String note) {
    final oldStatus = _claimStatusName(c.status);
    c.status = accept ? ClaimStatus.accepted : ClaimStatus.rejected;
    c.finalized = true;
    c.directorNote = note.isEmpty ? null : note;
    _log(
      current!,
      accept ? 'Décision finale : acceptée' : 'Décision finale : rejetée',
      '$oldStatus → ${_claimStatusName(c.status)}',
      entityType: AuditEntityType.claim,
      entityId: c.id,
      entityLabel: _claimInfo(c),
    );
    if (accept) _applyAccepted(c);
    notifyListeners();
    _persistIfNeeded();
  }

  void reopenSession(Session session, {String? reason}) {
    final actor = current;
    if (actor == null || actor.role != Role.director) {
      throw StateError('Only the director can reopen a session.');
    }
    if (!isSessionValidated(session)) {
      throw StateError('Only a validated session can be reopened.');
    }
    _validatedSessions[session.id] = false;
    for (final student in students) {
      final record = recordOf(session.id, student.id);
      if (record != null) record.validated = false;
    }
    final normalizedReason = reason?.trim();
    _log(
      actor,
      'Réouverture de séance',
      normalizedReason == null || normalizedReason.isEmpty
          ? 'Validée → Rouverte'
          : 'Validée → Rouverte · Motif : $normalizedReason',
      entityType: AuditEntityType.session,
      entityId: session.id,
      entityLabel: _sessionInfo(session),
    );
    notifyListeners();
    _persistIfNeeded();
  }

  void _applyAccepted(Claim c) {
    final r = _records[c.recordKey];
    if (r == null) return;
    final oldStatus = r.status;
    r.status = AttendanceStatus.justifiedAbsence;
    r.validated = true;
    r.updatedAt = DateTime.now();
    _log(
      current!,
      'Correction',
      '${oldStatus.label} → ${AttendanceStatus.justifiedAbsence.label} après acceptation de la réclamation',
      entityType: AuditEntityType.attendance,
      entityId: r.key,
      entityLabel:
          '${userById(c.studentId).name} · ${_sessionInfo(sessionById(c.sessionId))}',
    );
  }

  // ---------- Audit ----------
  void _log(
    AppUser actor,
    String action,
    String detail, {
    required AuditEntityType entityType,
    required String entityId,
    required String entityLabel,
  }) {
    audit.add(
      AuditEntry(
        time: DateTime.now(),
        actor: actor.name,
        actorRole: actor.role,
        action: action,
        entityType: entityType,
        entityId: entityId,
        entityLabel: entityLabel,
        detail: detail,
      ),
    );
  }

  String _sessionInfo(Session s) =>
      '${s.course.name} ${dayLabel(s.start)} ${hm(s.start)}';

  String _claimInfo(Claim c) =>
      '${userById(c.studentId).name} — ${_sessionInfo(sessionById(c.sessionId))}';

  String _claimStatusName(ClaimStatus status) => switch (status) {
        ClaimStatus.pending => 'En attente',
        ClaimStatus.accepted => 'Acceptée',
        ClaimStatus.rejected => 'Rejetée',
        ClaimStatus.escalated => 'Escaladée au directeur',
      };

  String _roleName(Role r) => switch (r) {
        Role.student => 'Étudiant',
        Role.teacher => 'Enseignant',
        Role.director => 'Directeur',
      };

  Map<String, dynamic> _snapshot() => {
        'version': 1,
        'absenceAlertThreshold': _absenceAlertThreshold,
        'courses': [
          for (final course in courses)
            {
              'id': course.id,
              'name': course.name,
              'teacherId': course.teacherId,
            },
        ],
        'sessions': [
          for (final session in sessions)
            {
              'id': session.id,
              'courseId': session.course.id,
              'start': session.start.toIso8601String(),
              'end': session.end.toIso8601String(),
              'room': session.room,
            },
        ],
        'records': [
          for (final record in _records.values)
            {
              'sessionId': record.sessionId,
              'studentId': record.studentId,
              'status': record.status.name,
              'selfDeclared': record.selfDeclared,
              'validated': record.validated,
              'updatedAt': record.updatedAt.toIso8601String(),
            },
        ],
        'claims': [
          for (final claim in claims)
            {
              'id': claim.id,
              'sessionId': claim.sessionId,
              'studentId': claim.studentId,
              'message': claim.message,
              'createdAt': claim.createdAt.toIso8601String(),
              'status': claim.status.name,
              'finalized': claim.finalized,
              'teacherNote': claim.teacherNote,
              'directorNote': claim.directorNote,
            },
        ],
        'audit': [
          for (final entry in audit)
            {
              'time': entry.time.toIso8601String(),
              'actor': entry.actor,
              'actorRole': entry.actorRole?.name,
              'action': entry.action,
              'entityType': entry.entityType.name,
              'entityId': entry.entityId,
              'entityLabel': entry.entityLabel,
              'detail': entry.detail,
            },
        ],
        'validatedSessions': _validatedSessions,
        'teacherClassrooms': {
          for (final entry in _teacherClassrooms.entries)
            entry.key: [
              for (final classroom in entry.value)
                {
                  'className': classroom.className,
                  'room': classroom.room,
                  'courseId': classroom.courseId,
                },
            ],
        },
      };

  void _restore(Map<String, dynamic> data) {
    if (_readInt(data['version'], 'version') != 1) {
      throw const FormatException('Unsupported stored data version.');
    }
    _absenceAlertThreshold =
        _readInt(data['absenceAlertThreshold'], 'absenceAlertThreshold');
    if (_absenceAlertThreshold < 0) {
      throw const FormatException('Stored alert threshold cannot be negative.');
    }

    courses
      ..clear()
      ..addAll([
        for (final value in _readList(data['courses'], 'courses'))
          _courseFromJson(_readObject(value, 'course')),
      ]);

    sessions.clear();
    for (final value in _readList(data['sessions'], 'sessions')) {
      final item = _readObject(value, 'session');
      final courseId = _readString(item['courseId'], 'session.courseId');
      sessions.add(
        Session(
          id: _readString(item['id'], 'session.id'),
          course: courses.firstWhere((course) => course.id == courseId),
          start: _readDate(item['start'], 'session.start'),
          end: _readDate(item['end'], 'session.end'),
          room: _readString(item['room'], 'session.room'),
        ),
      );
    }

    _records.clear();
    for (final value in _readList(data['records'], 'records')) {
      final item = _readObject(value, 'attendance record');
      final record = AttendanceRecord(
        sessionId: _readString(item['sessionId'], 'record.sessionId'),
        studentId: _readString(item['studentId'], 'record.studentId'),
        status: AttendanceStatus.values.byName(
          _readString(item['status'], 'record.status'),
        ),
        selfDeclared: _readBool(item['selfDeclared'], 'record.selfDeclared'),
        validated: _readBool(item['validated'], 'record.validated'),
        updatedAt: _readDate(item['updatedAt'], 'record.updatedAt'),
      );
      _records[record.key] = record;
    }

    claims
      ..clear()
      ..addAll([
        for (final value in _readList(data['claims'], 'claims'))
          _claimFromJson(_readObject(value, 'claim')),
      ]);
    audit
      ..clear()
      ..addAll([
        for (final value in _readList(data['audit'], 'audit'))
          _auditFromJson(_readObject(value, 'audit entry')),
      ]);

    _validatedSessions
      ..clear()
      ..addAll(
        _readObject(data['validatedSessions'], 'validatedSessions').map(
          (key, value) => MapEntry(key, _readBool(value, 'validated session')),
        ),
      );

    _teacherClassrooms.clear();
    final classrooms =
        _readObject(data['teacherClassrooms'], 'teacherClassrooms');
    for (final entry in classrooms.entries) {
      _teacherClassrooms[entry.key] = [
        for (final value in _readList(entry.value, 'teacher classrooms'))
          _classroomFromJson(_readObject(value, 'teacher classroom')),
      ];
    }
  }

  Claim _claimFromJson(Map<String, dynamic> item) {
    final claim = Claim(
      id: _readString(item['id'], 'claim.id'),
      sessionId: _readString(item['sessionId'], 'claim.sessionId'),
      studentId: _readString(item['studentId'], 'claim.studentId'),
      message: _readString(item['message'], 'claim.message'),
      createdAt: _readDate(item['createdAt'], 'claim.createdAt'),
    )
      ..status = ClaimStatus.values.byName(
        _readString(item['status'], 'claim.status'),
      )
      ..finalized = _readBool(item['finalized'], 'claim.finalized')
      ..teacherNote =
          _readNullableString(item['teacherNote'], 'claim.teacherNote')
      ..directorNote =
          _readNullableString(item['directorNote'], 'claim.directorNote');
    return claim;
  }

  AuditEntry _auditFromJson(Map<String, dynamic> item) => AuditEntry(
        time: _readDate(item['time'], 'audit.time'),
        actor: _readString(item['actor'], 'audit.actor'),
        actorRole: item['actorRole'] == null
            ? null
            : Role.values.byName(
                _readString(item['actorRole'], 'audit.actorRole'),
              ),
        action: _readString(item['action'], 'audit.action'),
        entityType: AuditEntityType.values.byName(
          _readString(item['entityType'], 'audit.entityType'),
        ),
        entityId: _readNullableString(item['entityId'], 'audit.entityId'),
        entityLabel: _readString(item['entityLabel'], 'audit.entityLabel'),
        detail: _readString(item['detail'], 'audit.detail'),
      );

  TeacherClassroom _classroomFromJson(Map<String, dynamic> item) =>
      TeacherClassroom(
        className: _readString(item['className'], 'classroom.className'),
        room: _readString(item['room'], 'classroom.room'),
        courseId: _readString(item['courseId'], 'classroom.courseId'),
      );

  Course _courseFromJson(Map<String, dynamic> item) => Course(
        id: _readString(item['id'], 'course.id'),
        name: _readString(item['name'], 'course.name'),
        teacherId: _readString(item['teacherId'], 'course.teacherId'),
      );

  void _persistIfNeeded() {
    final repository = _repository;
    if (repository == null) return;
    final snapshot = _snapshot();
    _pendingPersistence = _pendingPersistence.then((_) async {
      try {
        await repository.save(snapshot);
        _persistenceError = null;
      } catch (error) {
        _persistenceError = error;
      }
      notifyListeners();
    });
  }

  static Map<String, dynamic> _readObject(Object? value, String field) {
    if (value is Map<String, dynamic>) return value;
    throw FormatException('Expected an object for $field.');
  }

  static List<dynamic> _readList(Object? value, String field) {
    if (value is List<dynamic>) return value;
    throw FormatException('Expected a list for $field.');
  }

  static String _readString(Object? value, String field) {
    if (value is String) return value;
    throw FormatException('Expected text for $field.');
  }

  static String? _readNullableString(Object? value, String field) {
    if (value == null || value is String) return value as String?;
    throw FormatException('Expected optional text for $field.');
  }

  static int _readInt(Object? value, String field) {
    if (value is int) return value;
    throw FormatException('Expected an integer for $field.');
  }

  static bool _readBool(Object? value, String field) {
    if (value is bool) return value;
    throw FormatException('Expected a boolean for $field.');
  }

  static DateTime _readDate(Object? value, String field) =>
      DateTime.tryParse(_readString(value, field)) ??
      (throw FormatException('Invalid date for $field.'));

  // ---------- Données de démonstration ----------
  void _seed() {
    users.addAll(const [
      AppUser(id: 's1', name: 'Amine Gharbi', role: Role.student),
      AppUser(id: 's2', name: 'Sarra Mejri', role: Role.student),
      AppUser(id: 's3', name: 'Yassine Hamdi', role: Role.student),
      AppUser(id: 's4', name: 'Lina Chaabane', role: Role.student),
      AppUser(id: 's5', name: 'Nour Ben Amor', role: Role.student),
      AppUser(id: 's6', name: 'Adam Gharbi', role: Role.student),
      AppUser(id: 's7', name: 'Mariem Kacem', role: Role.student),
      AppUser(id: 's8', name: 'Wassim Ben Youssef', role: Role.student),
      AppUser(id: 's9', name: 'Yasmine Jaziri', role: Role.student),
      AppUser(id: 's10', name: 'Fares Mansour', role: Role.student),
      AppUser(id: 't1', name: 'Mme Trabelsi', role: Role.teacher),
      AppUser(id: 't2', name: 'M. Ben Salah', role: Role.teacher),
      AppUser(id: 't3', name: 'Mme Bouaziz', role: Role.teacher),
      AppUser(id: 't4', name: 'M. Khelifi', role: Role.teacher),
      AppUser(id: 't5', name: 'M. Jebali', role: Role.teacher),
      AppUser(id: 'd1', name: 'M. Karray', role: Role.director),
    ]);
    courses.addAll(const [
      Course(id: 'c1', name: 'Algorithmique', teacherId: 't1'),
      Course(id: 'c2', name: 'Bases de données', teacherId: 't2'),
      Course(id: 'c3', name: 'Réseaux', teacherId: 't3'),
      Course(id: 'c4', name: 'Anglais', teacherId: 't4'),
      Course(id: 'c5', name: 'Sécurité informatique', teacherId: 't5'),
    ]);
    for (final student in students) {
      final index = int.parse(student.id.substring(1));
      _studentClasses[student.id] = index <= 5
          ? 'L1 Informatique · Groupe A'
          : 'L1 Informatique · Groupe B';
    }
    _teacherClassrooms.addAll({
      't1': [
        const TeacherClassroom(
          className: 'L1 Informatique · Groupe A',
          room: 'A101',
          courseId: 'c1',
        ),
      ],
      't2': [
        const TeacherClassroom(
          className: 'L1 Informatique · Groupe A',
          room: 'B204',
          courseId: 'c2',
        ),
      ],
      't3': [
        const TeacherClassroom(
          className: 'L1 Informatique · Groupe B',
          room: 'C305',
          courseId: 'c3',
        ),
      ],
      't4': [
        const TeacherClassroom(
          className: 'L1 Informatique · Groupe B',
          room: 'A102',
          courseId: 'c4',
        ),
      ],
      't5': [
        const TeacherClassroom(
          className: 'L1 Informatique · Groupe A',
          room: 'Lab-2',
          courseId: 'c5',
        ),
      ],
    });

    final now = DateTime.now();
    weekStart = DateTime(now.year, now.month, now.day - (now.weekday - 1));

    // (jour 0-4, heure, index du cours, salle)
    const slots = [
      (0, 8, 0, 'A101'),
      (0, 10, 1, 'B204'),
      (0, 14, 4, 'Lab-2'),
      (1, 8, 2, 'C305'),
      (1, 14, 3, 'A102'),
      (2, 8, 1, 'B204'),
      (2, 10, 0, 'A101'),
      (2, 14, 4, 'Lab-2'),
      (3, 8, 3, 'A102'),
      (3, 10, 2, 'C305'),
      (4, 8, 0, 'A101'),
      (4, 10, 4, 'Lab-2'),
    ];

    var n = 0;
    final studentList = students;
    for (final week in [-7, 0]) {
      for (final (day, hour, ci, room) in slots) {
        n++;
        final start = DateTime(
            weekStart.year, weekStart.month, weekStart.day + week + day, hour);
        final s = Session(
          id: 'se$n',
          course: courses[ci],
          start: start,
          end: start.add(const Duration(hours: 2)),
          room: room,
        );
        sessions.add(s);
        if (s.end.isBefore(now)) {
          _validatedSessions[s.id] = true;
          for (var i = 0; i < studentList.length; i++) {
            final v = n * 7 + i * 3;
            final st = v % 9 == 0
                ? AttendanceStatus.absent
                : v % 11 == 0
                    ? AttendanceStatus.late
                    : AttendanceStatus.present;
            _records['${s.id}|${studentList[i].id}'] = AttendanceRecord(
              sessionId: s.id,
              studentId: studentList[i].id,
              status: st,
              selfDeclared: false,
              validated: true,
              updatedAt: s.end,
            );
          }
        }
      }
    }
    audit.add(
      AuditEntry(
        time: now,
        actor: 'Système',
        actorRole: null,
        action: 'Initialisation',
        entityType: AuditEntityType.system,
        entityId: 'demo-data',
        entityLabel: 'Données de démonstration',
        detail: 'Données de démonstration chargées',
      ),
    );
  }
}
