import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'models.dart';

const kMotivation = [
  'Rejections are plot twists, not endings.',
  'One thoughtful application beats ten copy-pasted ones.',
  'Update a record today. Tiny steps still count as steps.',
  'Your future employer is also looking for you. Awkward, but true.',
  'Deadlines are scary. Calendars are brave. Use the calendar.',
  'You are allowed to rest. The tracker will wait.',
  'Progress is not a straight line. Mostly it is a doodle.',
  'Check the circular twice, pay the fee once.',
  'Every "no" shrinks the list of places that are not for you.',
  'Quality > quantity. Always.',
  'Be proud of the work you already did. Seriously.',
  'Hydrate, then apply.',
];

class Notifier {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(const InitializationSettings(android: android));
      _ready = true;
    } catch (e) {
      debugPrint('notification init failed: $e');
    }
  }

  /// Asks for the Android 13+ notification permission. Returns whether it is granted.
  static Future<bool> requestPermission() async {
    await init();
    try {
      final impl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await impl?.requestNotificationsPermission();
      return granted ?? true;
    } catch (e) {
      debugPrint('permission request failed: $e');
      return false;
    }
  }

  static NotificationDetails _details(String ch) {
    final names = {
      'pay': 'Payment reminders',
      'evt': 'Exams, interviews & reminders',
      'mot': 'Encouragement',
    };
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'pjt_$ch',
        names[ch] ?? 'Reminders',
        channelDescription: names[ch],
        importance: ch == 'mot' ? Importance.defaultImportance : Importance.high,
        priority: ch == 'mot' ? Priority.defaultPriority : Priority.high,
      ),
    );
  }

  static DateTime _respectQuiet(DateTime t, int s, int e) {
    if (s == e) return t;
    final m = t.hour * 60 + t.minute;
    final inQuiet = s < e ? (m >= s && m < e) : (m >= s || m < e);
    if (!inQuiet) return t;
    var r = DateTime(t.year, t.month, t.day, e ~/ 60, e % 60);
    if (!r.isAfter(t)) r = r.add(const Duration(days: 1));
    return r;
  }

  static Future<void> _at(Profile p, int id, String title, String body, DateTime when,
      String ch, {bool quiet = true}) async {
    final t = quiet ? _respectQuiet(when, p.quietStart, p.quietEnd) : when;
    if (t.isBefore(DateTime.now().add(const Duration(seconds: 20)))) return;
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(t, tz.UTC), // absolute instant, so no local-zone lookup is needed
      _details(ch),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Cancels everything and re-creates the schedule for the active profile.
  /// Paid / closed applications simply get no payment reminders, so paying cancels them.
  static Future<void> rescheduleAll(Profile? p, List<AppRecord> apps) async {
    try {
      await init();
      await _plugin.cancelAll();
      if (p == null || !p.notifOn) return;
      final now = DateTime.now();

      for (final a in apps) {
        if (a.id == null || a.isClosed) continue;
        final base = a.id! * 10;
        final who = a.org.isEmpty ? a.displayTitle : '${a.org} • ${a.displayTitle}';

        if (a.needsPayment) {
          if (a.nudgeAt != null) {
            await _at(p, base, 'Payment still pending',
                "$who — the fee won't pay itself. Mark it paid once done.", a.nudgeAt!, 'pay');
          }
          final d = a.paymentDeadline;
          if (d != null) {
            await _at(p, base + 1, 'Payment deadline tomorrow', who,
                DateTime(d.year, d.month, d.day - 1, 10), 'pay');
            await _at(p, base + 2, 'Payment deadline today', who,
                DateTime(d.year, d.month, d.day, 8), 'pay');
          }
        }

        if (a.reminderAt != null) {
          await _at(p, base + 5, 'Reminder', who, a.reminderAt!, 'evt', quiet: false);
        }

        final e = a.eventDate;
        if (e != null && !a.eventDone) {
          final label = eventLabel(a);
          await _at(p, base + 3, '$label tomorrow', who,
              DateTime(e.year, e.month, e.day - 1, 18), 'evt');
          await _at(p, base + 4, '$label today — good luck!', who,
              DateTime(e.year, e.month, e.day, 7, 30), 'evt');
        }
      }

      if (p.motivDays > 0) {
        for (var k = 0; k < 4; k++) {
          final day = DateTime(now.year, now.month, now.day).add(Duration(days: p.motivDays * (k + 1)));
          await _at(p, 1900000000 + k, 'Personal Job Tracker',
              kMotivation[(now.day + k) % kMotivation.length],
              DateTime(day.year, day.month, day.day, 11), 'mot');
        }
      }
    } catch (e) {
      debugPrint('reschedule failed: $e');
    }
  }

  static Future<void> test() async {
    await init();
    await _plugin.show(1899999999, 'Personal Job Tracker',
        'Test ping! If you can read this, reminders work.', _details('evt'));
  }
}
