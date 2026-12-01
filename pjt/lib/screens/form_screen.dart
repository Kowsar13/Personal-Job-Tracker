import 'package:flutter/material.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

class ApplicationFormScreen extends StatefulWidget {
  final String category;
  final AppRecord? existing;
  const ApplicationFormScreen({super.key, required this.category, this.existing});
  @override
  State<ApplicationFormScreen> createState() => _FormState();
}

class _FormState extends State<ApplicationFormScreen> {
  final _form = GlobalKey<FormState>();
  late final AppRecord a;
  late final TextEditingController _org, _position, _title, _url, _userId, _password, _notes;
  bool _showPw = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    a = widget.existing?.copy() ?? AppRecord.blank(widget.category);
    _org = TextEditingController(text: a.org);
    _position = TextEditingController(text: a.position);
    _title = TextEditingController(text: a.title);
    _url = TextEditingController(text: a.url);
    _userId = TextEditingController(text: a.userId);
    _password = TextEditingController(text: a.password);
    _notes = TextEditingController(text: a.notes);
  }

  @override
  void dispose() {
    for (final c in [_org, _position, _title, _url, _userId, _password, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  Widget _lab(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 6),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
      );

  Widget _gap() => const SizedBox(height: 12);

  Widget _chips(List<String> opts, String sel, ValueChanged<String> on, {bool colored = false}) {
    return Wrap(spacing: 8, runSpacing: 4, children: [
      for (final o in opts)
        ChoiceChip(
          label: Text(o,
              style: TextStyle(fontWeight: FontWeight.w700, color: sel == o ? Colors.white : null)),
          selected: sel == o,
          showCheckmark: false,
          selectedColor: colored ? statusColor(o) : Px.purple,
          onSelected: (_) => setState(() => on(o)),
        ),
    ]);
  }

  Widget _dateTile(String label, DateTime? v, ValueChanged<DateTime?> set) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () async {
        final d = await showDatePicker(
          context: context,
          initialDate: v ?? DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (d != null) setState(() => set(d));
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: v != null
              ? IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => set(null)))
              : const Icon(Icons.calendar_month),
        ),
        child: Text(v == null ? 'Not set' : fmtDate(v)),
      ),
    );
  }

  Future<DateTime?> _pickDateTime(DateTime? init) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: init ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (d == null || !mounted) return null;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(init ?? now.add(const Duration(hours: 1))),
    );
    if (t == null) return null;
    return DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  Widget _dateTimeTile(String label, DateTime? v, String empty, ValueChanged<DateTime?> set,
      {bool clearable = true}) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () async {
        final r = await _pickDateTime(v);
        if (r != null) setState(() => set(r));
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: (v != null && clearable)
              ? IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => set(null)))
              : const Icon(Icons.alarm),
        ),
        child: Text(v == null ? empty : fmtDateTime(v)),
      ),
    );
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    _saving = true;
    a.org = _org.text.trim();
    a.position = _position.text.trim();
    a.title = _title.text.trim();
    var u = _url.text.trim();
    if (u.isNotEmpty && !u.contains('://')) u = 'https://$u';
    a.url = u;
    a.userId = _userId.text.trim();
    a.password = _password.text;
    a.notes = _notes.text.trim();
    final nav = Navigator.of(context);
    await commit(context, a);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final cat = a.category;
    final gov = cat == Cat.gov;
    final priv = cat == Cat.private;
    final other = cat == Cat.other;
    final eventLbl = gov
        ? 'Exam date (optional)'
        : priv
            ? 'Interview date (optional)'
            : 'Key date / deadline (optional)';

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.existing == null ? 'NEW' : 'EDIT'} · ${Cat.shortLabel(cat).toUpperCase()}'),
        actions: [TextButton(onPressed: _save, child: const Text('SAVE'))],
      ),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 40), children: [
          if (other) ...[
            _lab('Type'),
            _chips(St.kinds, a.kind, (v) => a.kind = v),
            _gap(),
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title *'),
              validator: _req,
            ),
            _gap(),
            TextFormField(
              controller: _org,
              decoration: const InputDecoration(labelText: 'Organization *'),
              validator: _req,
            ),
          ] else ...[
            const SizedBox(height: 8),
            TextFormField(
              controller: _org,
              decoration: InputDecoration(labelText: priv ? 'Company *' : 'Organization *'),
              validator: _req,
            ),
            _gap(),
            TextFormField(
              controller: _position,
              decoration: InputDecoration(labelText: priv ? 'Position *' : 'Post / position *'),
              validator: _req,
            ),
            if (gov) ...[
              _gap(),
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(labelText: 'Job / circular title'),
              ),
            ],
          ],
          _gap(),
          TextFormField(
            controller: _url,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(labelText: gov ? 'Application URL (optional)' : 'Link (optional)'),
          ),
          if (gov) ...[
            _gap(),
            TextFormField(
              controller: _userId,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Application ID / User ID'),
            ),
            _gap(),
            TextFormField(
              controller: _password,
              obscureText: !_showPw,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Password',
                suffixIcon: IconButton(
                  icon: Icon(_showPw ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => _showPw = !_showPw),
                ),
              ),
            ),
          ],
          _gap(),
          _dateTile('Application date', a.appDate, (v) => a.appDate = v),
          _lab('Status'),
          _chips(St.forCategory(cat), a.status, (v) => a.status = v, colored: true),
          if (gov) ...[
            _lab('Payment'),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Unpaid'), icon: Icon(Icons.hourglass_bottom)),
                ButtonSegment(value: true, label: Text('Paid'), icon: Icon(Icons.check_circle_outline)),
              ],
              selected: {a.paid},
              onSelectionChanged: (v) => setState(() {
                a.paid = v.first;
                if (a.paid) a.nudgeAt = null;
              }),
            ),
            _gap(),
            _dateTile('Payment deadline (optional)', a.paymentDeadline, (v) => a.paymentDeadline = v),
            if (!a.paid) ...[
              _gap(),
              _dateTimeTile('Payment reminder', a.nudgeAt, 'Automatic: ~12 hours after saving',
                  (v) => a.nudgeAt = v,
                  clearable: false),
            ],
            _lab('Admit card'),
            _chips(St.admit, a.admitCard, (v) => a.admitCard = v),
          ],
          _gap(),
          _dateTile(eventLbl, a.eventDate, (v) => a.eventDate = v),
          if (gov || priv) ...[
            _gap(),
            Text(gov ? 'Is the exam over?' : 'Is the interview over?',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            const SizedBox(height: 6),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                    value: false,
                    label: Text(gov ? 'Not yet' : 'Not yet'),
                    icon: const Icon(Icons.schedule)),
                ButtonSegment(
                    value: true,
                    label: Text(gov ? 'Exam over' : 'Interview over'),
                    icon: const Icon(Icons.task_alt)),
              ],
              selected: {a.eventDone},
              onSelectionChanged: (v) => setState(() => a.eventDone = v.first),
            ),
          ],
          _gap(),
          _dateTimeTile('Custom reminder (optional)', a.reminderAt, 'None', (v) => a.reminderAt = v),
          _gap(),
          TextFormField(
            controller: _notes,
            minLines: 3,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Notes', alignLabelWithHint: true),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16), backgroundColor: Px.purple),
            child: const Text('SAVE',
                style: TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800)),
          ),
        ]),
      ),
    );
  }
}
