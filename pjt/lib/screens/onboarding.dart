import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../models.dart';
import '../notifications.dart';
import '../pixel.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

const _interestOptions = [
  'Software / IT',
  'IoT & Embedded',
  'AI / ML',
  'Research',
  'Banking & Finance',
  'Teaching',
  'Engineering',
  'Civil Service',
  'Healthcare',
  'Design',
  'Data',
  'Higher Studies',
];

/// First-launch setup, "add another profile" and "edit profile" all use this screen.
class ProfileEditorScreen extends StatefulWidget {
  final Profile? existing;
  final bool firstRun;
  const ProfileEditorScreen({super.key, this.existing, this.firstRun = false});
  @override
  State<ProfileEditorScreen> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<ProfileEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _custom;
  final Set<String> _sel = {};
  int _avatar = 0;
  String? _photo;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _avatar = e?.avatar ?? 0;
    _photo = e?.photo;
    final extra = <String>[];
    for (final t in (e?.interests ?? '').split(',')) {
      final s = t.trim();
      if (s.isEmpty) continue;
      if (_interestOptions.contains(s)) {
        _sel.add(s);
      } else {
        extra.add(s);
      }
    }
    _custom = TextEditingController(text: extra.join(', '));
  }

  @override
  void dispose() {
    _name.dispose();
    _custom.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final x = await ImagePicker()
          .pickImage(source: ImageSource.gallery, maxWidth: 600, imageQuality: 85);
      if (x == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final dest = '${dir.path}/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(x.path).copy(dest);
      if (mounted) setState(() => _photo = dest);
    } catch (e) {
      if (mounted) toast(context, 'Could not load that photo: $e');
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final s = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final interests = [
      ..._sel,
      if (_custom.text.trim().isNotEmpty) _custom.text.trim(),
    ].join(', ');
    final e = widget.existing;
    if (e == null) {
      await s.addProfile(Profile(
        name: _name.text.trim(),
        avatar: _avatar,
        photo: _photo,
        interests: interests,
      ));
      Notifier.requestPermission(); // asks for Android notification permission
    } else {
      e.name = _name.text.trim();
      e.avatar = _avatar;
      e.photo = _photo;
      e.interests = interests;
      await s.saveProfile(e);
      for (final b in s.takeFresh()) {
        messenger.showSnackBar(SnackBar(content: Text('Badge unlocked: ${b.name}! ${b.cheer}')));
      }
    }
    if (!widget.firstRun) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.firstRun
          ? null
          : AppBar(title: Text(widget.existing == null ? 'NEW PROFILE' : 'EDIT PROFILE')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            if (widget.firstRun) ...[
              const Center(child: PixelArt('briefcase', size: 80)),
              const SizedBox(height: 12),
              const Text('WELCOME, PLAYER ONE',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w900, fontSize: 22)),
              const SizedBox(height: 8),
              Text(
                'Set up your profile. Everything stays on this phone: no login, no cloud, no judgement.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).hintColor),
              ),
              const SizedBox(height: 20),
            ],
            Center(child: Avatar(avatar: _avatar, photo: _photo, size: 96)),
            const SizedBox(height: 14),
            Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
              for (var i = 0; i < kAvatarSprites.length; i++)
                GestureDetector(
                  onTap: () => setState(() {
                    _avatar = i;
                    _photo = null;
                  }),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: (_photo == null && _avatar == i) ? Px.purple : Colors.transparent,
                          width: 3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Avatar(avatar: i, size: 52),
                  ),
                ),
            ]),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              TextButton.icon(
                onPressed: _pickPhoto,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Use a photo (optional)'),
              ),
              if (_photo != null)
                TextButton(onPressed: () => setState(() => _photo = null), child: const Text('Remove')),
            ]),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Your name *'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Every hero needs a name' : null,
            ),
            const SectionTitle('Career interests'),
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final o in _interestOptions)
                FilterChip(
                  label: Text(o),
                  selected: _sel.contains(o),
                  onSelected: (v) => setState(() => v ? _sel.add(o) : _sel.remove(o)),
                ),
            ]),
            const SizedBox(height: 12),
            TextFormField(
              controller: _custom,
              decoration: const InputDecoration(
                  labelText: 'Anything else?', hintText: 'e.g. Robotics, Bank PO, Lecturer'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16), backgroundColor: Px.purple),
              child: Text(widget.existing == null ? 'START MY QUEST' : 'SAVE',
                  style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
      ),
    );
  }
}
