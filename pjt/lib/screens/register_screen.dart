import 'package:flutter/material.dart';
import '../models.dart';
import '../pixel.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'common.dart';
import 'filters.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _filter = AppFilter();
  final _search = TextEditingController();
  final _hScroll = ScrollController();

  // header label, sort key, width
  static const _cols = [
    ('#', '', 44.0),
    ('Category', 'category', 130.0),
    ('Organization', 'org', 190.0),
    ('Position / title', 'position', 210.0),
    ('Date', 'date', 110.0),
    ('Payment', 'payment', 100.0),
    ('Status', 'status', 140.0),
  ];
  static final double _total = _cols.fold(0.0, (sum, c) => sum + c.$3);

  @override
  void dispose() {
    _search.dispose();
    _hScroll.dispose();
    super.dispose();
  }

  Widget _cell(double w, Widget child) => SizedBox(
        width: w,
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: child),
      );

  Widget _header() {
    return Container(
      color: Px.deepPurple,
      child: Row(children: [
        for (final c in _cols)
          InkWell(
            onTap: c.$2.isEmpty
                ? null
                : () => setState(() {
                      if (_filter.sort == c.$2) {
                        _filter.asc = !_filter.asc;
                      } else {
                        _filter.sort = c.$2;
                        _filter.asc = true;
                      }
                    }),
            child: _cell(
              c.$3,
              SizedBox(
                height: 44,
                child: Row(children: [
                  Flexible(
                    child: Text(c.$1.toUpperCase(),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white, fontFamily: 'monospace', fontWeight: FontWeight.w800, fontSize: 11)),
                  ),
                  if (_filter.sort == c.$2)
                    Icon(_filter.asc ? Icons.arrow_upward : Icons.arrow_downward, size: 14, color: Px.yellow),
                ]),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _row(int i, AppRecord a, bool dark) {
    final zebra = i.isEven
        ? (dark ? Px.nightCard : Colors.white)
        : (dark ? const Color(0xFF191529) : const Color(0xFFF6EFDA));
    return InkWell(
      onTap: () => openDetail(context, a.id!),
      child: Container(
        color: zebra,
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          _cell(_cols[0].$3, Text('${i + 1}', style: TextStyle(color: Theme.of(context).hintColor))),
          _cell(
            _cols[1].$3,
            Row(children: [
              PixelArt(Cat.sprite(a.category), size: 20),
              const SizedBox(width: 6),
              Flexible(child: Text(Cat.shortLabel(a.category), overflow: TextOverflow.ellipsis)),
            ]),
          ),
          _cell(_cols[2].$3,
              Text(a.org.isEmpty ? '—' : a.org, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
          _cell(_cols[3].$3, Text(a.displayTitle, maxLines: 2, overflow: TextOverflow.ellipsis)),
          _cell(_cols[4].$3, Text(fmtDate(a.appDate), style: const TextStyle(fontSize: 12))),
          _cell(
            _cols[5].$3,
            a.isGov
                ? Align(alignment: Alignment.centerLeft, child: Pill(a.paid ? 'Paid' : 'Unpaid', paymentColor(a.paid), size: 9))
                : Text('—', style: TextStyle(color: Theme.of(context).hintColor)),
          ),
          _cell(
            _cols[6].$3,
            Align(alignment: Alignment.centerLeft, child: Pill(a.status, statusColor(a.status), size: 9)),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final dark = isDark(context);
    final list = _filter.apply(s.apps);

    return Scaffold(
      appBar: AppBar(
        title: const Text('APPLICATION REGISTER'),
        actions: [
          IconButton(
            tooltip: 'Filter & sort',
            icon: Badge(isLabelVisible: _filter.active, child: const Icon(Icons.tune)),
            onPressed: () => showFilterSheet(context, _filter, s.apps,
                showCategory: true, onApplied: () => setState(() {})),
          ),
        ],
      ),
      body: s.apps.isEmpty
          ? const EmptyState(
              sprite: 'grid',
              title: 'The register is empty',
              subtitle: 'Add an application from any tab and it shows up here, spreadsheet-style. Very official.',
            )
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _filter.query = v),
                  decoration: InputDecoration(
                    hintText: 'Search everything…',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => setState(() {
                              _search.clear();
                              _filter.query = '';
                            }),
                          ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
                child: Row(children: [
                  Text('${list.length} of ${s.apps.length} records · tap a header to sort · swipe sideways',
                      style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
                ]),
              ),
              Expanded(
                child: list.isEmpty
                    ? EmptyState(
                        sprite: 'ghost',
                        title: 'No rows match',
                        subtitle: 'The spreadsheet is judging your filters.',
                        actionLabel: 'Clear filters',
                        onAction: () => setState(() {
                          _search.clear();
                          _filter.assign(AppFilter());
                        }),
                      )
                    : Scrollbar(
                        controller: _hScroll,
                        child: SingleChildScrollView(
                          controller: _hScroll,
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                            width: _total,
                            child: Column(children: [
                              _header(),
                              Expanded(
                                child: ListView.builder(
                                  padding: const EdgeInsets.only(bottom: 24),
                                  itemCount: list.length,
                                  itemBuilder: (_, i) => _row(i, list[i], dark),
                                ),
                              ),
                            ]),
                          ),
                        ),
                      ),
              ),
            ]),
    );
  }
}
