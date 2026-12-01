import 'package:flutter/material.dart';
import '../badges.dart';
import '../models.dart';
import '../pixel.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'common.dart';

class DashboardScreen extends StatelessWidget {
  final void Function(int) onGoTo;
  const DashboardScreen({super.key, required this.onGoTo});

  Widget _stat(String sprite, String label, int n, VoidCallback tap) {
    return Expanded(
      child: PixelCard(
        onTap: tap,
        child: Row(children: [
          PixelArt(sprite, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$n', style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w900, fontSize: 22)),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.active!;
    final hint = Theme.of(context).hintColor;
    final pending = s.pendingPayments;
    final events = s.upcomingEvents;
    final counts = s.statusCounts;
    final recent = s.recent(5);
    final total = s.apps.length;
    final soon = pending.where((a) => a.paymentDeadline != null && daysUntil(a.paymentDeadline!) <= 7).length;
    final hour = DateTime.now().hour;
    final hi = hour < 12 ? 'Good morning' : hour < 18 ? 'Good afternoon' : 'Good evening';

    return Scaffold(
      appBar: AppBar(
        title: const Text('DASHBOARD'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => onGoTo(5),
              child: Avatar(avatar: p.avatar, photo: p.photo, size: 36),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => quickAdd(context),
        backgroundColor: Px.purple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('QUICK ADD', style: TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800)),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 12, 96), children: [
        // ---- hero ----
        PixelCard(
          color: Px.deepPurple,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Avatar(avatar: p.avatar, photo: p.photo, size: 64),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$hi, ${p.name}!',
                      style: const TextStyle(
                          fontFamily: 'monospace', fontWeight: FontWeight.w900, fontSize: 18, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text('Lv.${s.level} · ${s.levelTitle}', style: const TextStyle(color: Colors.white70)),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: s.levelProgress,
                minHeight: 12,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation<Color>(Px.yellow),
              ),
            ),
            const SizedBox(height: 4),
            Text('${s.score} pts · ${s.pointsToNext} to next level',
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 10),
            Text('"${s.dailyMessage}"',
                style: const TextStyle(color: Colors.white, fontStyle: FontStyle.italic)),
          ]),
        ),

        // ---- stats ----
        const SectionTitle('Overview'),
        Row(children: [
          _stat('grid', 'Total', total, () => onGoTo(4)),
          _stat('gov', 'Government', s.countCat(Cat.gov), () => onGoTo(1)),
        ]),
        Row(children: [
          _stat('briefcase', 'Private', s.countCat(Cat.private), () => onGoTo(2)),
          _stat('star', 'Other', s.countCat(Cat.other), () => onGoTo(3)),
        ]),

        // ---- pending payments ----
        SectionTitle(
          'Pending payments',
          trailing: soon > 0 ? Pill('$soon due within 7d', Px.orange) : null,
        ),
        PixelCard(
          child: pending.isEmpty
              ? Row(children: [
                  const PixelArt('coin', size: 32),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('No unpaid fees. Your wallet and your conscience are both clear.')),
                ])
              : Column(children: [
                  for (final a in pending.take(4))
                    InkWell(
                      onTap: () => openDetail(context, a.id!),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(a.displayTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text(a.org, maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 12, color: hint)),
                            ]),
                          ),
                          a.paymentDeadline == null
                              ? Pill('No deadline', Px.grey)
                              : Pill(dueText(a.paymentDeadline!), dueColor(a.paymentDeadline!)),
                        ]),
                      ),
                    ),
                  if (pending.length > 4)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('+ ${pending.length - 4} more in the Gov tab', style: TextStyle(fontSize: 12, color: hint)),
                    ),
                ]),
        ),

        // ---- upcoming ----
        const SectionTitle('Coming up: exams & interviews'),
        PixelCard(
          child: events.isEmpty
              ? Row(children: [
                  const PixelArt('cal', size: 32),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('Nothing scheduled. Enjoy the calm before the quest.')),
                ])
              : Column(children: [
                  for (final a in events.take(5))
                    InkWell(
                      onTap: () => openDetail(context, a.id!),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${eventLabel(a)} · ${a.displayTitle}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text('${a.org} · ${fmtDate(a.eventDate)}',
                                  maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 12, color: hint)),
                            ]),
                          ),
                          Pill(dueText(a.eventDate!), dueColor(a.eventDate!)),
                        ]),
                      ),
                    ),
                ]),
        ),

        // ---- status overview ----
        const SectionTitle('Status overview'),
        PixelCard(
          child: total == 0
              ? const Text('Nothing to chart yet. The bar is on a coffee break.')
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: SizedBox(
                      height: 16,
                      child: Row(children: [
                        for (final st in St.all)
                          if ((counts[st] ?? 0) > 0)
                            Expanded(flex: counts[st]!, child: Container(color: statusColor(st))),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    for (final st in St.all)
                      if ((counts[st] ?? 0) > 0) Pill('$st · ${counts[st]}', statusColor(st)),
                  ]),
                ]),
        ),

        // ---- recent ----
        SectionTitle(
          'Recent applications',
          trailing: TextButton(onPressed: () => onGoTo(4), child: const Text('See register')),
        ),
        if (recent.isEmpty)
          PixelCard(
            onTap: () => quickAdd(context),
            child: Row(children: [
              const PixelArt('ghost', size: 36),
              const SizedBox(width: 12),
              const Expanded(child: Text('Nothing yet. Tap QUICK ADD and give this page something to brag about.')),
            ]),
          )
        else
          for (final a in recent) ApplicationCard(a),

        // ---- badges ----
        const SectionTitle('Achievements'),
        PixelCard(
          onTap: () => onGoTo(5),
          child: Row(children: [
            for (final b in kBadges.take(6))
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: PixelArt(b.sprite, size: 28, grayscale: !s.unlocked.contains(b.id)),
              ),
            const Spacer(),
            Text('${s.unlocked.length}/$kBadgeCount',
                style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800)),
          ]),
        ),
      ]),
    );
  }
}
