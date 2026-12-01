import 'package:flutter/material.dart';
import '../models.dart';
import '../pixel.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'common.dart';
import 'filters.dart';

class CategoryScreen extends StatefulWidget {
  final String category;
  const CategoryScreen({super.key, required this.category});
  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final _filter = AppFilter();
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String get _emptyTitle {
    switch (widget.category) {
      case Cat.gov:
        return 'No circulars tracked yet';
      case Cat.private:
        return 'Nothing here but dust bunnies';
      default:
        return 'The opportunity shelf is bare';
    }
  }

  String get _emptySub {
    switch (widget.category) {
      case Cat.gov:
        return 'Add your first government application. The forms are long, but the tracker is short.';
      case Cat.private:
        return 'Add a private-sector application. Even a "Draft" counts. We will not tell.';
      default:
        return 'Internships, scholarships, trainings… add the first one and watch this page wake up.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final c = widget.category;
    final all = s.apps.where((a) => a.category == c).toList();
    final list = _filter.apply(all);
    final statuses = St.forCategory(c);

    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          PixelArt(Cat.sprite(c), size: 28),
          const SizedBox(width: 10),
          Flexible(child: Text(Cat.label(c).toUpperCase(), overflow: TextOverflow.ellipsis)),
        ]),
        actions: [
          IconButton(
            tooltip: 'Filter & sort',
            icon: Badge(isLabelVisible: _filter.active, child: const Icon(Icons.tune)),
            onPressed: () => showFilterSheet(context, _filter, all,
                showCategory: false, onApplied: () => setState(() {})),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(context, c),
        backgroundColor: Px.purple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('ADD', style: TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800)),
      ),
      body: all.isEmpty
          ? EmptyState(
              sprite: Cat.sprite(c),
              title: _emptyTitle,
              subtitle: _emptySub,
              actionLabel: 'Add the first one',
              onAction: () => openForm(context, c),
            )
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _filter.query = v),
                  decoration: InputDecoration(
                    hintText: 'Search organization, post, notes…',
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
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final st in [null, ...statuses])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(st ?? 'All',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _filter.status == st ? Colors.white : null)),
                          selected: _filter.status == st,
                          showCheckmark: false,
                          selectedColor: st == null ? Px.purple : statusColor(st),
                          onSelected: (_) => setState(() => _filter.status = st),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('${list.length} of ${all.length} shown',
                      style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? EmptyState(
                        sprite: 'ghost',
                        title: 'Nothing matches',
                        subtitle: 'Your filters are being picky. Loosen them a little.',
                        actionLabel: 'Clear filters',
                        onAction: () => setState(() {
                          _search.clear();
                          _filter.assign(AppFilter());
                        }),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 12, 96),
                        itemCount: list.length,
                        itemBuilder: (_, i) => ApplicationCard(list[i]),
                      ),
              ),
            ]),
    );
  }
}
