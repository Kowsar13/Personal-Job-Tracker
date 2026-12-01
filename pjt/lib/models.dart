class Cat {
  static const gov = 'gov';
  static const private = 'private';
  static const other = 'other';
  static const all = [gov, private, other];

  static String label(String c) =>
      c == gov ? 'Government Jobs' : c == private ? 'Private Jobs' : 'Other Opportunities';
  static String shortLabel(String c) =>
      c == gov ? 'Government' : c == private ? 'Private' : 'Other';
  static String sprite(String c) => c == gov ? 'gov' : c == private ? 'briefcase' : 'star';
}

class St {
  static const draft = 'Draft';
  static const applied = 'Applied';
  static const exam = 'Exam Scheduled';
  static const interview = 'Interview';
  static const selected = 'Selected';
  static const rejected = 'Rejected';
  static const all = [draft, applied, exam, interview, selected, rejected];

  static List<String> forCategory(String c) {
    if (c == Cat.gov) return all;
    if (c == Cat.private) return [applied, interview, selected, rejected];
    return [draft, applied, interview, selected, rejected];
  }

  static const admit = ['Not released', 'Released', 'Downloaded'];
  static const kinds = ['Internship', 'Scholarship', 'Training', 'Other'];
}

/// Whole days from today (local) to [d]; negative = in the past.
int daysUntil(DateTime d) {
  final n = DateTime.now();
  return DateTime.utc(d.year, d.month, d.day)
      .difference(DateTime.utc(n.year, n.month, n.day))
      .inDays;
}

String? _s(DateTime? d) => d?.toIso8601String();
DateTime? _p(Object? v) => v is String ? DateTime.tryParse(v) : null;

class Profile {
  int? id;
  String name;
  int avatar;
  String? photo;
  String interests;
  bool notifOn;
  int quietStart; // minutes after midnight
  int quietEnd;
  int motivDays; // 0 = off
  final DateTime createdAt;

  Profile({
    this.id,
    required this.name,
    this.avatar = 0,
    this.photo,
    this.interests = '',
    this.notifOn = true,
    this.quietStart = 22 * 60,
    this.quietEnd = 7 * 60,
    this.motivDays = 7,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'avatar': avatar,
        'photo': photo,
        'interests': interests,
        'notif_on': notifOn ? 1 : 0,
        'quiet_start': quietStart,
        'quiet_end': quietEnd,
        'motiv_days': motivDays,
        'created_at': createdAt.toIso8601String(),
      };

  factory Profile.fromMap(Map<String, Object?> m) => Profile(
        id: m['id'] as int?,
        name: (m['name'] as String?) ?? 'Player',
        avatar: (m['avatar'] as int?) ?? 0,
        photo: m['photo'] as String?,
        interests: (m['interests'] as String?) ?? '',
        notifOn: ((m['notif_on'] as int?) ?? 1) == 1,
        quietStart: (m['quiet_start'] as int?) ?? 22 * 60,
        quietEnd: (m['quiet_end'] as int?) ?? 7 * 60,
        motivDays: (m['motiv_days'] as int?) ?? 7,
        createdAt: _p(m['created_at']),
      );
}

class AppRecord {
  int? id;
  int profileId;
  String category;
  String title; // circular title (gov) / opportunity title (other)
  String org; // organization / company
  String position;
  String url;
  String userId;
  String password;
  DateTime? appDate;
  bool paid;
  DateTime? paymentDeadline;
  String status;
  String admitCard;
  DateTime? eventDate; // exam (gov) / interview (private) / key date (other)
  bool eventDone; // exam / interview is over
  String kind; // other: Internship, Scholarship...
  String notes;
  DateTime? nudgeAt; // automatic unpaid reminder time
  DateTime? reminderAt; // manual custom reminder
  DateTime createdAt;
  DateTime updatedAt;

  AppRecord({
    this.id,
    this.profileId = 0,
    required this.category,
    this.title = '',
    this.org = '',
    this.position = '',
    this.url = '',
    this.userId = '',
    this.password = '',
    this.appDate,
    this.paid = false,
    this.paymentDeadline,
    this.status = St.applied,
    this.admitCard = 'Not released',
    this.eventDate,
    this.eventDone = false,
    this.kind = 'Internship',
    this.notes = '',
    this.nudgeAt,
    this.reminderAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  factory AppRecord.blank(String category) {
    final n = DateTime.now();
    return AppRecord(category: category, appDate: DateTime(n.year, n.month, n.day));
  }

  bool get isGov => category == Cat.gov;
  bool get isClosed => status == St.selected || status == St.rejected;
  bool get needsPayment => isGov && !paid && !isClosed;
  bool get submitted => status != St.draft;
  String get displayTitle => position.isNotEmpty ? position : (title.isNotEmpty ? title : '(untitled)');
  DateTime get sortDate => appDate ?? createdAt;

  AppRecord copy() => AppRecord.fromMap(toMap());

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'profile_id': profileId,
        'category': category,
        'title': title,
        'org': org,
        'position': position,
        'url': url,
        'user_id': userId,
        'password': password,
        'app_date': _s(appDate),
        'paid': paid ? 1 : 0,
        'payment_deadline': _s(paymentDeadline),
        'status': status,
        'admit_card': admitCard,
        'event_date': _s(eventDate),
        'event_done': eventDone ? 1 : 0,
        'kind': kind,
        'notes': notes,
        'nudge_at': _s(nudgeAt),
        'reminder_at': _s(reminderAt),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory AppRecord.fromMap(Map<String, Object?> m) => AppRecord(
        id: m['id'] as int?,
        profileId: (m['profile_id'] as int?) ?? 0,
        category: (m['category'] as String?) ?? Cat.private,
        title: (m['title'] as String?) ?? '',
        org: (m['org'] as String?) ?? '',
        position: (m['position'] as String?) ?? '',
        url: (m['url'] as String?) ?? '',
        userId: (m['user_id'] as String?) ?? '',
        password: (m['password'] as String?) ?? '',
        appDate: _p(m['app_date']),
        paid: ((m['paid'] as int?) ?? 0) == 1,
        paymentDeadline: _p(m['payment_deadline']),
        status: (m['status'] as String?) ?? St.applied,
        admitCard: (m['admit_card'] as String?) ?? 'Not released',
        eventDate: _p(m['event_date']),
        eventDone: ((m['event_done'] as int?) ?? 0) == 1,
        kind: (m['kind'] as String?) ?? 'Other',
        notes: (m['notes'] as String?) ?? '',
        nudgeAt: _p(m['nudge_at']),
        reminderAt: _p(m['reminder_at']),
        createdAt: _p(m['created_at']),
        updatedAt: _p(m['updated_at']),
      );
}

String eventLabel(AppRecord a) {
  if (a.category == Cat.gov) return a.status == St.interview ? 'Interview' : 'Exam';
  if (a.category == Cat.private) return 'Interview';
  return 'Key date';
}

/// Label for the "is it over?" option, or null for categories without it.
String? eventDoneLabel(AppRecord a) =>
    a.category == Cat.gov ? 'Exam' : a.category == Cat.private ? 'Interview' : null;
