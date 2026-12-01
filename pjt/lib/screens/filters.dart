import 'package:flutter/material.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

class AppFilter {
  String query = '';
  String? category;
  String? status;
  String? payment; // 'paid' | 'unpaid'
  String? org;
  DateTimeRange? range;
  String sort = 'date';
  bool asc = false;

  bool get active =>
      category != null || status != null || payment != null || org != null || range != null;

  AppFilter copy() => AppFilter()..assign(this);

  void assign(AppFilter o) {
    query = o.query;
    category = o.category;
    status = o.status;
    payment = o.payment;
    org = o.org;
    range = o.range;
    sort = o.sort;
    asc = o.asc;
  }

  List<AppRecord> apply(List<AppRecord> src) {
    final q = query.trim().toLowerCase();
    final l = src.where((a) {
      if (category != null && a.category != category) return false;
      if (status != null && a.status != status) return false;
      if (org != null && a.org != org) return false;
      if (payment != null) {
        if (!a.isGov) return false;
        if ((payment == 'paid') != a.paid) return false;
      }
      if (range != null) {
        final d = a.sortDate;
        final dd = DateTime(d.year, d.month, d.day);
        if (dd.isBefore(range!.start) || dd.isAfter(range!.end)) return false;
      }
      if (q.isNotEmpty) {
        final hay =
            '${a.org} ${a.position} ${a.title} ${a.notes} ${a.status} ${a.kind} ${Cat.label(a.category)}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    int cmp(AppRecord a, AppRecord b) {
      switch (sort) {
        case 'org':
          return a.org.toLowerCase().compareTo(b.org.toLowerCase());
        case 'position':
          return a.displayTitle.toLowerCase().compareTo(b.displayTitle.toLowerCase());
        case 'status':
          return St.all.indexOf(a.status).compareTo(St.all.indexOf(b.status));
        case 'payment':
          return (a.isGov ? (a.paid ? 1 : 0) : 2).compareTo(b.isGov ? (b.paid ? 1 : 0) : 2);
        case 'category':
          return a.category.compareTo(b.category);
        default:
          return a.sortDate.compareTo(b.sortDate);
      }
    }

    l.sort((a, b) => asc ? cmp(a, b) : cmp(b, a));
    return l;
  }
}

Future<void> showFilterSheet(
  BuildContext context,
  AppFilter f,
  List<AppRecord> source, {
  required bool showCategory,
  required VoidCallback onApplied,
}) async {
  final r = await showModalBottomSheet<AppFilter>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _FilterSheet(initial: f.copy(), source: source, showCategory: showCategory),
  );
  if (r != null) {
    f.assign(r);
    onApplied();
  }
}

class _FilterSheet extends StatefulWidget {
  final AppFilter initial;
  final List<AppRecord> source;
  final bool showCategory;
  const _FilterSheet({required this.initial, required this.source, required this.showCategory});
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late AppFilter f;

  @override
  void initState() {
    super.initState();
    f = widget.initial;
  }

  Widget _opt(String label, bool sel, VoidCallback tap) => ChoiceChip(
        label: Text(label),
        selected: sel,
        showCheckmark: false,
        onSelected: (_) => setState(tap),
      );

  @override
  Widget build(BuildContext context) {
    final orgs = widget.source.map((a) => a.org).where((o) => o.isNotEmpty).toSet().toList()..sort();
    const sorts = [
      ('date', 'Date'),
      ('org', 'Organization'),
      ('position', 'Position'),
      ('status', 'Status'),
      ('payment', 'Payment'),
      ('category', 'Category'),
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (widget.showCategory) ...[
            const SectionTitle('Category'),
            Wrap(spacing: 8, runSpacing: 4, children: [
              _opt('All', f.category == null, () => f.category = null),
              for (final c in Cat.all)
                _opt(Cat.shortLabel(c), f.category == c, () => f.category = c),
            ]),
          ],
          const SectionTitle('Status'),
          Wrap(spacing: 8, runSpacing: 4, children: [
            _opt('All', f.status == null, () => f.status = null),
            for (final s in St.all) _opt(s, f.status == s, () => f.status = s),
          ]),
          const SectionTitle('Payment (government jobs)'),
          Wrap(spacing: 8, children: [
            _opt('Any', f.payment == null, () => f.payment = null),
            _opt('Paid', f.payment == 'paid', () => f.payment = 'paid'),
            _opt('Unpaid', f.payment == 'unpaid', () => f.payment = 'unpaid'),
          ]),
          if (orgs.isNotEmpty) ...[
            const SectionTitle('Organization'),
            Wrap(spacing: 8, runSpacing: 4, children: [
              _opt('Any', f.org == null, () => f.org = null),
              for (final o in orgs.take(40)) _opt(o, f.org == o, () => f.org = o),
            ]),
          ],
          const SectionTitle('Application date'),
          Row(children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.date_range),
              label: Text(f.range == null
                  ? 'Any date'
                  : '${fmtDate(f.range!.start)} – ${fmtDate(f.range!.end)}'),
              onPressed: () async {
                final r = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                  initialDateRange: f.range,
                );
                if (r != null) setState(() => f.range = r);
              },
            ),
            if (f.range != null)
              IconButton(onPressed: () => setState(() => f.range = null), icon: const Icon(Icons.clear)),
          ]),
          const SectionTitle('Sort by'),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final s in sorts) _opt(s.$2, f.sort == s.$1, () => f.sort = s.$1),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            _opt('Ascending', f.asc, () => f.asc = true),
            _opt('Descending', !f.asc, () => f.asc = false),
          ]),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, AppFilter()..query = f.query),
                child: const Text('RESET'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.pop(context, f),
                style: FilledButton.styleFrom(backgroundColor: Px.purple),
                child: const Text('APPLY'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
