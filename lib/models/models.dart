enum Role { student, teacher, director }

enum AttendanceStatus { unreported, present, late, absent, justifiedAbsence }

enum ClaimStatus { pending, accepted, rejected, escalated }

enum AuditEntityType {
  authentication,
  attendance,
  session,
  claim,
  teacherClassroom,
  settings,
  system,
}

extension AuditEntityTypeX on AuditEntityType {
  String get label => switch (this) {
        AuditEntityType.authentication => 'Compte',
        AuditEntityType.attendance => 'Présence',
        AuditEntityType.session => 'Séance',
        AuditEntityType.claim => 'Réclamation',
        AuditEntityType.teacherClassroom => 'Affectation',
        AuditEntityType.settings => 'Paramètres',
        AuditEntityType.system => 'Système',
      };
}

extension AttendanceStatusX on AttendanceStatus {
  String get label => switch (this) {
        AttendanceStatus.unreported => 'Non renseigné',
        AttendanceStatus.present => 'Présent',
        AttendanceStatus.late => 'Retard',
        AttendanceStatus.absent => 'Absent',
        AttendanceStatus.justifiedAbsence => 'Absence justifiée',
      };
}

class AppUser {
  const AppUser({required this.id, required this.name, required this.role});
  final String id;
  final String name;
  final Role role;
}

String demoEmailFor(AppUser user) {
  final parts = user.name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9 ]'), '')
      .split(RegExp(r'\s+'));
  if (parts.first == 'm' || parts.first == 'mme') parts.removeAt(0);
  return '${parts.join('.')}@demo.assiduite.tn';
}

class Course {
  const Course({required this.id, required this.name, required this.teacherId});
  final String id;
  final String name;
  final String teacherId;
}

class TeacherClassroom {
  const TeacherClassroom({
    required this.className,
    required this.room,
    required this.courseId,
  });

  final String className;
  final String room;
  final String courseId;
}

class Session {
  const Session({
    required this.id,
    required this.course,
    required this.start,
    required this.end,
    required this.room,
  });
  final String id;
  final Course course;
  final DateTime start;
  final DateTime end;
  final String room;
}

class AttendanceRecord {
  AttendanceRecord({
    required this.sessionId,
    required this.studentId,
    required this.status,
    required this.selfDeclared,
    required this.validated,
    required this.updatedAt,
  });
  final String sessionId;
  final String studentId;
  AttendanceStatus status;
  bool selfDeclared; // saisi à l'origine par l'étudiant
  bool validated; // confirmé par l'enseignant
  DateTime updatedAt;

  String get key => '$sessionId|$studentId';
}

class Claim {
  Claim({
    required this.id,
    required this.sessionId,
    required this.studentId,
    required this.message,
    required this.createdAt,
  });
  final String id;
  final String sessionId;
  final String studentId;
  final String message;
  final DateTime createdAt;
  ClaimStatus status = ClaimStatus.pending;
  bool finalized = false; // décision finale du directeur
  String? teacherNote;
  String? directorNote;

  String get recordKey => '$sessionId|$studentId';
}

class AuditEntry {
  const AuditEntry({
    required this.time,
    required this.actor,
    required this.actorRole,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.entityLabel,
    required this.detail,
  });

  final DateTime time;
  final String actor;
  final Role? actorRole;
  final String action;
  final AuditEntityType entityType;
  final String? entityId;
  final String entityLabel;
  final String detail;
}

class Stats {
  const Stats(this.present, this.late, this.absent, {this.justified = 0});
  final int present;
  final int late;
  final int absent;
  final int justified;
  int get total => present + late + absent;
  double get rate => total == 0 ? 0 : (present + late) / total;
}
