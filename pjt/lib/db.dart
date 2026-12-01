import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'models.dart';

class Db {
  static Database? _d;

  static Future<Database> get db async {
    if (_d != null) return _d!;
    final path = p.join(await getDatabasesPath(), 'job_tracker.db');
    _d = await openDatabase(path, version: 2, onUpgrade: (db, oldV, newV) async {
      if (oldV < 2) {
        await db.execute('ALTER TABLE applications ADD COLUMN event_done INTEGER DEFAULT 0');
      }
    }, onCreate: (db, v) async {
      await db.execute('CREATE TABLE profiles('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, avatar INTEGER, photo TEXT, '
          'interests TEXT, notif_on INTEGER, quiet_start INTEGER, quiet_end INTEGER, '
          'motiv_days INTEGER, created_at TEXT)');
      await db.execute('CREATE TABLE applications('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, profile_id INTEGER NOT NULL, category TEXT NOT NULL, '
          'title TEXT, org TEXT, position TEXT, url TEXT, user_id TEXT, password TEXT, app_date TEXT, '
          'paid INTEGER, payment_deadline TEXT, status TEXT, admit_card TEXT, event_date TEXT, event_done INTEGER DEFAULT 0, '
          'kind TEXT, notes TEXT, nudge_at TEXT, reminder_at TEXT, created_at TEXT, updated_at TEXT)');
      await db.execute('CREATE INDEX idx_app_profile ON applications(profile_id)');
      await db.execute('CREATE TABLE badges('
          'profile_id INTEGER NOT NULL, badge TEXT NOT NULL, unlocked_at TEXT, '
          'PRIMARY KEY(profile_id, badge))');
      await db.execute('CREATE TABLE kv(k TEXT PRIMARY KEY, v TEXT)');
    });
    return _d!;
  }

  // ---- key/value ----
  static Future<String?> getKv(String k) async {
    final d = await db;
    final r = await d.query('kv', where: 'k = ?', whereArgs: [k]);
    return r.isEmpty ? null : r.first['v'] as String?;
  }

  static Future<void> setKv(String k, String v) async {
    final d = await db;
    await d.insert('kv', {'k': k, 'v': v}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ---- profiles ----
  static Future<List<Profile>> profiles() async {
    final d = await db;
    final rows = await d.query('profiles', orderBy: 'id');
    return rows.map((r) => Profile.fromMap(r)).toList();
  }

  static Future<int> insertProfile(Profile pr) async {
    final d = await db;
    return d.insert('profiles', pr.toMap());
  }

  static Future<void> updateProfile(Profile pr) async {
    final d = await db;
    final m = pr.toMap()..remove('id');
    await d.update('profiles', m, where: 'id = ?', whereArgs: [pr.id]);
  }

  static Future<void> deleteProfile(int id) async {
    final d = await db;
    await d.transaction((txn) async {
      await txn.delete('applications', where: 'profile_id = ?', whereArgs: [id]);
      await txn.delete('badges', where: 'profile_id = ?', whereArgs: [id]);
      await txn.delete('profiles', where: 'id = ?', whereArgs: [id]);
    });
  }

  // ---- applications ----
  static Future<List<AppRecord>> apps(int profileId) async {
    final d = await db;
    final rows = await d.query('applications',
        where: 'profile_id = ?', whereArgs: [profileId], orderBy: 'id');
    return rows.map((r) => AppRecord.fromMap(r)).toList();
  }

  static Future<int> insertApp(AppRecord a) async {
    final d = await db;
    return d.insert('applications', a.toMap());
  }

  static Future<void> updateApp(AppRecord a) async {
    final d = await db;
    final m = a.toMap()..remove('id');
    await d.update('applications', m, where: 'id = ?', whereArgs: [a.id]);
  }

  static Future<void> deleteApp(int id) async {
    final d = await db;
    await d.delete('applications', where: 'id = ?', whereArgs: [id]);
  }

  // ---- badges ----
  static Future<Set<String>> badges(int profileId) async {
    final d = await db;
    final rows = await d.query('badges', where: 'profile_id = ?', whereArgs: [profileId]);
    return rows.map((r) => r['badge'] as String).toSet();
  }

  static Future<void> addBadge(int profileId, String badge) async {
    final d = await db;
    await d.insert(
      'badges',
      {'profile_id': profileId, 'badge': badge, 'unlocked_at': DateTime.now().toIso8601String()},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  // ---- backup ----
  static Future<Map<String, dynamic>> dump() async {
    final d = await db;
    final profs = await d.query('profiles', orderBy: 'id');
    final out = <Map<String, dynamic>>[];
    for (final pr in profs) {
      final m = Map<String, dynamic>.from(pr);
      m['applications'] =
          await d.query('applications', where: 'profile_id = ?', whereArgs: [pr['id']]);
      m['badges'] = await d.query('badges', where: 'profile_id = ?', whereArgs: [pr['id']]);
      out.add(m);
    }
    return {
      'app': 'personal_job_tracker',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'profiles': out,
    };
  }

  static Future<void> restore(Map<String, dynamic> data) async {
    final d = await db;
    final list = data['profiles'] as List;
    await d.transaction((txn) async {
      await txn.delete('applications');
      await txn.delete('badges');
      await txn.delete('profiles');
      for (final item in list) {
        final pm = Map<String, Object?>.from(item as Map);
        final apps = (pm.remove('applications') as List?) ?? [];
        final badges = (pm.remove('badges') as List?) ?? [];
        await txn.insert('profiles', pm);
        for (final a in apps) {
          await txn.insert('applications', Map<String, Object?>.from(a as Map));
        }
        for (final b in badges) {
          await txn.insert('badges', Map<String, Object?>.from(b as Map));
        }
      }
    });
  }
}
