import 'package:flutter/material.dart';
import '../models.dart';
import '../pixel.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail_screen.dart';
import 'form_screen.dart';

void openDetail(BuildContext c, int id) =>
    Navigator.push(c, MaterialPageRoute(builder: (_) => DetailScreen(id: id)));

void openForm(BuildContext c, String cat, {AppRecord? existing}) => Navigator.push(
    c, MaterialPageRoute(builder: (_) => ApplicationFormScreen(category: cat, existing: existing)));

void quickAdd(BuildContext context) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final cat in Cat.all)
          ListTile(
            leading: PixelArt(Cat.sprite(cat), size: 36),
            title: Text(Cat.label(cat),
                style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800)),
            onTap: () {
              Navigator.pop(c);
              openForm(context, cat);
            },
          ),
        const SizedBox(height: 8),
      ]),
    ),
  );
}

class ApplicationCard extends StatelessWidget {
  final AppRecord a;
  const ApplicationCard(this.a, {super.key});

  @override
  Widget build(BuildContext context) {
    final sc = statusColor(a.status);
    final hint = Theme.of(context).hintColor;
    return PixelCard(
      onTap: () => openDetail(context, a.id!),
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 8, color: sc),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.displayTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                if (a.org.isNotEmpty)
                  Text(a.org, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: hint)),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Pill(a.status, sc),
                  if (a.isGov) Pill(a.paid ? 'Paid' : 'Unpaid', paymentColor(a.paid)),
                  Text(fmtDate(a.appDate), style: TextStyle(fontSize: 12, color: hint)),
                ]),
                if (a.eventDone)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${eventLabel(a)} over ✓${a.eventDate == null ? '' : ' (${fmtDate(a.eventDate)})'}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Px.green),
                    ),
                  )
                else if (a.eventDate != null && !a.isClosed)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${eventLabel(a)}: ${fmtDate(a.eventDate)} (${dueText(a.eventDate!)})',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: dueColor(a.eventDate!)),
                    ),
                  ),
              ]),
            ),
          ),
          const Center(child: Padding(padding: EdgeInsets.only(right: 8), child: Icon(Icons.chevron_right))),
        ]),
      ),
    );
  }
}
