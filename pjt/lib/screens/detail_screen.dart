import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models.dart';
import '../pixel.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'form_screen.dart';

class DetailScreen extends StatefulWidget {
  final int id;
  const DetailScreen({super.key, required this.id});
  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  bool _showPw = false;

  Future<void> _copy(String v, String what) async {
    await Clipboard.setData(ClipboardData(text: v));
    if (mounted) toast(context, '$what copied');
  }

  Future<void> _open(String url) async {
    final u = url.contains('://') ? url : 'https://$url';
    try {
      final ok = await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
      if (!ok && mounted) toast(context, 'Could not open that link');
    } catch (_) {
      if (mounted) toast(context, 'Could not open that link');
    }
  }

  Future<void> _delete(AppRecord a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this record?'),
        content: const Text('This cannot be undone. The record will vanish like a pixel in the wind.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete', style: TextStyle(color: Px.red)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final nav = Navigator.of(context);
    await AppScope.read(context).deleteApp(a.id!);
    nav.pop();
  }

  Widget _row(String label, String value, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 120,
          child: Text(label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Theme.of(context).hintColor)),
        ),
        Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600))),
        if (trailing != null) trailing,
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final a = s.byId(widget.id);
    if (a == null) {
      return const Scaffold(body: EmptyState(sprite: 'ghost', title: 'Gone!', subtitle: 'This record has left the building.'));
    }
    final sc = statusColor(a.status);

    return Scaffold(
      appBar: AppBar(
        title: Text(Cat.shortLabel(a.category).toUpperCase()),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => ApplicationFormScreen(category: a.category, existing: a))),
          ),
          IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(a)),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 12, 40), children: [
        PixelCard(
          child: Row(children: [
            PixelArt(Cat.sprite(a.category), size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.displayTitle, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                if (a.org.isNotEmpty) Text(a.org, style: TextStyle(color: Theme.of(context).hintColor)),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  Pill(a.status, sc),
                  if (a.isGov) Pill(a.paid ? 'Paid' : 'Unpaid', paymentColor(a.paid)),
                ]),
              ]),
            ),
          ]),
        ),
        const SectionTitle('Quick status'),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final st in St.forCategory(a.category))
            ChoiceChip(
              label: Text(st,
                  style: TextStyle(fontWeight: FontWeight.w700, color: a.status == st ? Colors.white : null)),
              selected: a.status == st,
              showCheckmark: false,
              selectedColor: statusColor(st),
              onSelected: (_) {
                if (a.status != st) commit(context, a.copy()..status = st);
              },
            ),
        ]),
        if (a.isGov) ...[
          const SectionTitle('Payment'),
          PixelCard(
            child: Column(children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(a.paid ? 'Fee paid' : 'Fee not paid yet',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(a.paid
                    ? 'Payment reminders are off for this one.'
                    : 'You will get a nudge until this is marked paid.'),
                value: a.paid,
                onChanged: (v) => commit(context, a.copy()..paid = v),
              ),
              _row('Deadline', a.paymentDeadline == null
                  ? 'Not set'
                  : '${fmtDate(a.paymentDeadline)}  (${dueText(a.paymentDeadline!)})'),
              if (!a.paid) _row('Reminder', a.nudgeAt == null ? 'Automatic' : fmtDateTime(a.nudgeAt)),
            ]),
          ),
        ],
        if (eventDoneLabel(a) != null) ...[
          SectionTitle('${eventDoneLabel(a)} progress'),
          PixelCard(
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(a.eventDone ? '${eventDoneLabel(a)} is over' : '${eventDoneLabel(a)} not done yet',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(a.eventDone
                  ? 'Reminders for it are switched off. Fingers crossed!'
                  : 'Switch on once it is over.'),
              value: a.eventDone,
              onChanged: (v) => commit(context, a.copy()..eventDone = v),
            ),
          ),
        ],
        const SectionTitle('Details'),
        PixelCard(
          child: Column(children: [
            _row('Applied on', fmtDate(a.appDate)),
            if (a.category == Cat.other) _row('Type', a.kind),
            if (a.isGov && a.title.isNotEmpty) _row('Circular', a.title),
            if (a.eventDate != null)
              _row(eventLabel(a), '${fmtDate(a.eventDate)}  (${dueText(a.eventDate!)})'),
            if (a.isGov) _row('Admit card', a.admitCard),
            if (a.reminderAt != null) _row('Custom reminder', fmtDateTime(a.reminderAt)),
            if (a.url.isNotEmpty)
              _row('Link', a.url,
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Open',
                        onPressed: () => _open(a.url),
                        icon: const Icon(Icons.open_in_new, size: 20)),
                    IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Copy',
                        onPressed: () => _copy(a.url, 'Link'),
                        icon: const Icon(Icons.copy, size: 20)),
                  ])),
          ]),
        ),
        if (a.isGov && (a.userId.isNotEmpty || a.password.isNotEmpty)) ...[
          const SectionTitle('Login details'),
          PixelCard(
            child: Column(children: [
              if (a.userId.isNotEmpty)
                _row('ID / User', a.userId,
                    trailing: IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _copy(a.userId, 'ID'),
                        icon: const Icon(Icons.copy, size: 20))),
              if (a.password.isNotEmpty)
                _row('Password', _showPw ? a.password : '••••••••',
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() => _showPw = !_showPw),
                          icon: Icon(_showPw ? Icons.visibility_off : Icons.visibility, size: 20)),
                      IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _copy(a.password, 'Password'),
                          icon: const Icon(Icons.copy, size: 20)),
                    ])),
            ]),
          ),
        ],
        if (a.notes.isNotEmpty) ...[
          const SectionTitle('Notes'),
          PixelCard(child: SizedBox(width: double.infinity, child: Text(a.notes))),
        ],
        const SizedBox(height: 8),
        Center(
          child: Text('Added ${fmtDate(a.createdAt)} · updated ${fmtDate(a.updatedAt)}',
              style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
        ),
      ]),
    );
  }
}
