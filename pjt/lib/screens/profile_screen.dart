import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../badges.dart';
import '../models.dart';
import '../notifications.dart';
import '../pixel.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'onboarding.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> _pickQuiet(bool start) async {
    final s = AppScope.read(context);
    final p = s.active!;
    final cur = start ? p.quietStart : p.quietEnd;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay(hour: cur ~/ 60, minute: cur % 60));
    if (t == null) return;
    final m = t.hour * 60 + t.minute;
    if (start) {
      p.quietStart = m;
    } else {
      p.quietEnd = m;
    }
    await s.saveProfile(p);
  }

  Future<void> _toggleNotifs(bool v) async {
    final s = AppScope.read(context);
    final p = s.active!;
    var on = v;
    if (v) {
      on = await Notifier.requestPermission();
      if (!on && mounted) {
        toast(context, 'Notification permission was denied. Enable it in Android settings.');
      }
    }
    p.notifOn = on;
    await s.saveProfile(p);
  }

  Future<void> _export() async {
    final s = AppScope.read(context);
    try {
      final f = await s.writeExport();
      await Share.shareXFiles([XFile(f.path)], subject: 'Personal Job Tracker backup');
    } catch (e) {
      if (mounted) toast(context, 'Export failed: $e');
    }
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(action)),
        ],
      ),
    );
    return r == true;
  }

  Future<void> _import() async {
    final s = AppScope.read(context);
    try {
      final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
      final path = (r == null || r.files.isEmpty) ? null : r.files.first.path;
      if (path == null) return;
      final text = await File(path).readAsString();
      if (!mounted) return;
      final ok = await _confirm('Replace all data?',
          'Importing replaces ALL profiles and records on this phone with the backup file.', 'Replace');
      if (!ok) return;
      final err = await s.importText(text);
      if (mounted) toast(context, err ?? 'Backup restored. Welcome back!');
    } catch (e) {
      if (mounted) toast(context, 'Import failed: $e');
    }
  }

  Future<void> _restoreSnapshot() async {
    final s = AppScope.read(context);
    final f = await s.latestSnapshot();
    if (!mounted) return;
    if (f == null) {
      toast(context, 'No automatic snapshot yet. One is made each day you open the app.');
      return;
    }
    final name = f.path.split('/').last;
    final ok = await _confirm('Restore snapshot?', 'Replace ALL data with $name?', 'Restore');
    if (!ok) return;
    final err = await s.importText(await f.readAsString());
    if (mounted) toast(context, err ?? 'Snapshot restored.');
  }

  void _badgeInfo(BadgeDef b, bool got) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Row(children: [
          PixelArt(b.sprite, size: 36, grayscale: !got),
          const SizedBox(width: 12),
          Expanded(child: Text(b.name)),
        ]),
        content: Text(got ? '${b.cheer}\n\n(${b.desc})' : 'How to unlock: ${b.desc}'),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
      ),
    );
  }

  Widget _tile(IconData icon, String title, String sub, VoidCallback onTap) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(sub),
        onTap: onTap,
      );

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.active!;
    final quietOn = p.quietStart != p.quietEnd;
    final hint = Theme.of(context).hintColor;

    return Scaffold(
      appBar: AppBar(title: const Text('PROFILE & SETTINGS')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 12, 40), children: [
        PixelCard(
          child: Row(children: [
            Avatar(avatar: p.avatar, photo: p.photo, size: 72),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w900, fontSize: 18)),
                Text('Lv.${s.level} · ${s.levelTitle} · ${s.score} pts', style: TextStyle(color: hint, fontSize: 12)),
                if (p.interests.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(p.interests, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                  ),
              ]),
            ),
            IconButton(
              tooltip: 'Edit profile',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => ProfileEditorScreen(existing: p))),
            ),
          ]),
        ),

        SectionTitle('Achievements · ${s.unlocked.length}/${kBadges.length}'),
        PixelCard(
          child: Wrap(spacing: 4, runSpacing: 8, children: [
            for (final b in kBadges)
              InkWell(
                onTap: () => _badgeInfo(b, s.unlocked.contains(b.id)),
                child: SizedBox(
                  width: 92,
                  child: Column(children: [
                    PixelArt(b.sprite, size: 40, grayscale: !s.unlocked.contains(b.id)),
                    const SizedBox(height: 4),
                    Text(b.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: s.unlocked.contains(b.id) ? null : hint)),
                  ]),
                ),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 4),
          child: Text(
            'Score rewards real progress: submitted, updated and paid records plus badges. '
            'It never drops, and rejections never cost you anything.',
            style: TextStyle(fontSize: 11, color: hint),
          ),
        ),

        const SectionTitle('Appearance'),
        PixelCard(
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('System')),
                ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ],
              selected: {s.themeMode},
              onSelectionChanged: (v) => s.setThemeMode(v.first),
            ),
          ),
        ),

        const SectionTitle('Notifications'),
        PixelCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Reminders for this profile', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Unpaid fees, payment deadlines, exams, interviews and custom reminders'),
              value: p.notifOn,
              onChanged: _toggleNotifs,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Quiet hours', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(quietOn
                  ? 'Nothing pings between ${fmtMinutes(p.quietStart)} and ${fmtMinutes(p.quietEnd)}'
                  : 'Off'),
              value: quietOn,
              onChanged: (v) async {
                p.quietStart = v ? 22 * 60 : 0;
                p.quietEnd = v ? 7 * 60 : 0;
                await s.saveProfile(p);
              },
            ),
            if (quietOn)
              Row(children: [
                OutlinedButton(onPressed: () => _pickQuiet(true), child: Text('From ${fmtMinutes(p.quietStart)}')),
                const SizedBox(width: 10),
                OutlinedButton(onPressed: () => _pickQuiet(false), child: Text('Until ${fmtMinutes(p.quietEnd)}')),
              ]),
            const SizedBox(height: 12),
            const Text('Encouragement messages', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Off')),
                  ButtonSegment(value: 7, label: Text('Weekly')),
                  ButtonSegment(value: 3, label: Text('Every 3 days')),
                ],
                selected: {p.motivDays},
                onSelectionChanged: (v) async {
                  p.motivDays = v.first;
                  await s.saveProfile(p);
                },
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () async {
                final ok = await Notifier.requestPermission();
                if (!ok) {
                  if (mounted) toast(context, 'Permission denied. Enable notifications in Android settings.');
                  return;
                }
                await Notifier.test();
              },
              icon: const Icon(Icons.notifications_active_outlined),
              label: const Text('Send a test notification'),
            ),
          ]),
        ),

        const SectionTitle('Profiles on this phone'),
        PixelCard(
          child: Column(children: [
            for (final pr in s.profiles)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Avatar(avatar: pr.avatar, photo: pr.photo, size: 40),
                title: Text(pr.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(pr.id == p.id ? 'Active' : 'Tap to switch'),
                onTap: pr.id == p.id ? null : () => s.switchProfile(pr.id!),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Px.red),
                  onPressed: () async {
                    final ok = await _confirm('Delete "${pr.name}"?',
                        'This permanently deletes this profile and all of its records.', 'Delete');
                    if (ok) await s.deleteProfile(pr.id!);
                  },
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const ProfileEditorScreen())),
                icon: const Icon(Icons.person_add_alt),
                label: const Text('Add another profile'),
              ),
            ),
          ]),
        ),

        const SectionTitle('Data & backup'),
        PixelCard(
          child: Column(children: [
            _tile(Icons.ios_share, 'Export backup', 'Share a .json file with ALL profiles (save it to Drive, Files…)', _export),
            _tile(Icons.file_open_outlined, 'Import backup', 'Replace everything with a backup file', _import),
            _tile(Icons.history, 'Restore last auto-snapshot', 'A snapshot is saved automatically each day you open the app', _restoreSnapshot),
          ]),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.all(4),
          child: Text(
            'Everything lives in this app on this phone, with no account and no internet needed. '
            'Saved portal passwords are stored unencrypted in the app\'s private storage and are included in exported backups, '
            'so keep backup files somewhere safe. Uninstalling the app deletes its data, so export a backup first.',
            style: TextStyle(fontSize: 11, color: hint),
          ),
        ),
      ]),
    );
  }
}
