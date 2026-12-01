import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'badges.dart';
import 'db.dart';
import 'models.dart';
import 'notifications.dart';

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);
  static AppState of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppState read(BuildContext c) => c.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

const kLevelTitles = [
  'Fresh Spawn',
  'Resume Rookie',
  'Form Filler',
  'Deadline Dodger',
  'Interview Knight',
  'Career Wizard',
  'Legend',
];

class AppState extends ChangeNotifier {
  bool ready = false;
  List<Profile> profiles = [];
  Profile? active;
  List<AppRecord> apps = [];
  Set<String> unlocked = {};
  ThemeMode themeMode = ThemeMode.system;
  final List<BadgeDef> _fresh = [];

  // ---------- loading ----------
  Future<void> load() async {
    try {
      await Notifier.init();
      final t = await Db.getKv('theme');
      themeMode = t == 'light' ? ThemeMode.light : t == 'dark' ? ThemeMode.dark : ThemeMode.system;
      await _reloadAll(notify: false);
      await _snapshot();
    } catch (e) {
      debugPrint('load failed: $e');
    }
    ready = true;
    notifyListeners();
  }

  Profile? _find(int? id) {
    for (final p in profiles) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> _reloadAll({bool notify = true}) async {
    profiles = await Db.profiles();
    final aid = int.tryParse(await Db.getKv('active') ?? '');
    active = _find(aid) ?? (profiles.isEmpty ? null : profiles.first);
    if (active != null) await Db.setKv('active', '${active!.id}');
    await _loadProfileData();
    if (notify) notifyListeners();
  }

  Future<void> _loadProfileData() async {
    if (active == null) {
      apps = [];
      unlocked = {};
      await Notifier.rescheduleAll(null, []);
      return;
    }
    apps = await Db.apps(active!.id!);
    unlocked = await Db.badges(active!.id!);
    await _evaluate(false);
    await Notifier.rescheduleAll(active, apps);
  }

  Future<void> _afterChange({bool announce = true}) async {
    await _evaluate(announce);
    await Notifier.rescheduleAll(active, apps);
    notifyListeners();
  }

  // ---------- profiles ----------
  Future<void> addProfile(Profile p) async {
    p.id = await Db.insertProfile(p);
    profiles = await Db.profiles();
    active = _find(p.id);
    await Db.setKv('active', '${p.id}');
    await _loadProfileData();
    notifyListeners();
  }

  Future<void> saveProfile(Profile p) async {
    await Db.updateProfile(p);
    profiles = await Db.profiles();
    active = _find(p.id) ?? active;
    await _afterChange();
  }

  Future<void> switchProfile(int id) async {
    final p = _find(id);
    if (p == null) return;
    active = p;
    await Db.setKv('active', '$id');
    await _loadProfileData();
    notifyListeners();
  }

  Future<void> deleteProfile(int id) async {
    await Db.deleteProfile(id);
    await _reloadAll();
  }

  Future<void> setThemeMode(ThemeMode m) async {
    themeMode = m;
    await Db.setKv('theme', m == ThemeMode.light ? 'light' : m == ThemeMode.dark ? 'dark' : 'system');
    notifyListeners();
  }

  // ---------- applications ----------
  AppRecord? byId(int id) {
    for (final a in apps) {
      if (a.id == id) return a;
    }
    return null;
  }

  Future<void> saveApp(AppRecord a) async {
    final now = DateTime.now();
    a.profileId = active!.id!;
    a.updatedAt = now;
    if (a.isGov && !a.paid) {
      a.nudgeAt ??= now.add(const Duration(hours: 12)); // unpaid -> reminder within 24h
    } else {
      a.nudgeAt = null; // paid (or not gov) -> payment reminder cancelled
    }
    if (a.id == null) {
      a.createdAt = now;
      a.id = await Db.insertApp(a);
      apps.add(a);
    } else {
      await Db.updateApp(a);
      final i = apps.indexWhere((x) => x.id == a.id);
      if (i >= 0) {
        apps[i] = a;
      } else {
        apps.add(a);
      }
    }
    await _afterChange();
  }

  Future<void> deleteApp(int id) async {
    await Db.deleteApp(id);
    apps.removeWhere((a) => a.id == id);
    await _afterChange(announce: false);
  }

  // ---------- stats, score, badges ----------
  int countCat(String c) => apps.where((a) => a.category == c).length;

  Map<String, int> get statusCounts {
    final m = <String, int>{};
    for (final a in apps) {
      m[a.status] = (m[a.status] ?? 0) + 1;
    }
    return m;
  }

  List<AppRecord> get pendingPayments {
    final l = apps.where((a) => a.needsPayment).toList();
    l.sort((a, b) {
      final x = a.paymentDeadline, y = b.paymentDeadline;
      if (x == null && y == null) return 0;
      if (x == null) return 1;
      if (y == null) return -1;
      return x.compareTo(y);
    });
    return l;
  }

  List<AppRecord> get upcomingEvents {
    final l = apps
        .where((a) => !a.isClosed && !a.eventDone && a.eventDate != null && daysUntil(a.eventDate!) >= 0)
        .toList();
    l.sort((a, b) => a.eventDate!.compareTo(b.eventDate!));
    return l;
  }

  List<AppRecord> recent(int n) {
    final l = [...apps]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return l.take(n).toList();
  }

  Stats stats() {
    var bounce = false;
    final rej = apps.where((a) => a.status == St.rejected).toList();
    if (rej.isNotEmpty) {
      final first = rej.map((a) => a.updatedAt).reduce((x, y) => x.isBefore(y) ? x : y);
      bounce = apps.any((a) => a.createdAt.isAfter(first));
    }
    return Stats(
      submitted: apps.where((a) => a.submitted).length,
      gov: countCat(Cat.gov),
      priv: countCat(Cat.private),
      other: countCat(Cat.other),
      paid: apps.where((a) => a.isGov && a.paid).length,
      withNotes: apps.where((a) => a.notes.trim().isNotEmpty).length,
      interviews: apps.where((a) => a.status == St.interview).length,
      selected: apps.where((a) => a.status == St.selected).length,
      rejected: rej.length,
      withDates: apps.where((a) => a.eventDate != null).length,
      bounce: bounce,
      profileDone: (active?.interests.trim().isNotEmpty ?? false),
    );
  }

  /// Score only ever goes up with real progress. Volume is capped on purpose,
  /// and rejections / inactivity never subtract anything.
  int get score {
    final submitted = apps.where((a) => a.submitted).length;
    final progressed = apps
        .where((a) => a.notes.trim().isNotEmpty || a.status == St.exam || a.status == St.interview || a.status == St.selected)
        .length;
    final paid = apps.where((a) => a.isGov && a.paid).length;
    return min(submitted, 20) * 10 + min(progressed, 20) * 5 + min(paid, 10) * 8 + unlocked.length * 15;
  }

  int get level => score ~/ 60 + 1;
  String get levelTitle => kLevelTitles[min(level - 1, kLevelTitles.length - 1)];
  double get levelProgress => (score % 60) / 60;
  int get pointsToNext => 60 - (score % 60);

  String get dailyMessage {
    final n = DateTime.now();
    return kMotivation[(n.day + n.month * 3) % kMotivation.length];
  }

  Future<void> _evaluate(bool announce) async {
    if (active == null) return;
    final st = stats();
    for (final b in kBadges) {
      if (!unlocked.contains(b.id) && b.test(st)) {
        unlocked.add(b.id);
        await Db.addBadge(active!.id!, b.id);
        if (announce) _fresh.add(b);
      }
    }
  }

  List<BadgeDef> takeFresh() {
    final l = [..._fresh];
    _fresh.clear();
    return l;
  }

  // ---------- backup ----------
  String _two(int n) => n.toString().padLeft(2, '0');

  Future<File> writeExport() async {
    final dir = await getTemporaryDirectory();
    final t = DateTime.now();
    final f = File('${dir.path}/job_tracker_backup_${t.year}-${_two(t.month)}-${_two(t.day)}.json');
    await f.writeAsString(const JsonEncoder.withIndent('  ').convert(await Db.dump()));
    return f;
  }

  /// Returns null on success, or an error message.
  Future<String?> importText(String text) async {
    try {
      final data = jsonDecode(text);
      if (data is! Map || data['app'] != 'personal_job_tracker' || data['profiles'] is! List) {
        return 'That file is not a Personal Job Tracker backup.';
      }
      await Db.restore(Map<String, dynamic>.from(data));
      await _reloadAll();
      return null;
    } catch (e) {
      return 'Import failed: $e';
    }
  }

  Future<Directory> _backupDir() async {
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/backups');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Rolling automatic snapshot (one per day, last 5 kept) in the app's private folder.
  Future<void> _snapshot() async {
    try {
      if (profiles.isEmpty) return;
      final dir = await _backupDir();
      final d = DateTime.now();
      final f = File('${dir.path}/auto_${d.year}${_two(d.month)}${_two(d.day)}.json');
      await f.writeAsString(jsonEncode(await Db.dump()));
      final files = (await dir.list().toList()).whereType<File>().toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      while (files.length > 5) {
        await files.removeAt(0).delete();
      }
    } catch (e) {
      debugPrint('snapshot failed: $e');
    }
  }

  Future<File?> latestSnapshot() async {
    try {
      final dir = await _backupDir();
      final files = (await dir.list().toList()).whereType<File>().toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      return files.isEmpty ? null : files.last;
    } catch (_) {
      return null;
    }
  }
}
