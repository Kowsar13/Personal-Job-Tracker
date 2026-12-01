import 'package:flutter/material.dart';
import 'models.dart';
import 'pixel.dart';
import 'state.dart';
import 'theme.dart';

const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String two(int n) => n.toString().padLeft(2, '0');
String fmtDate(DateTime? d) => d == null ? '—' : '${d.day} ${_mon[d.month - 1]} ${d.year}';
String fmtDateTime(DateTime? d) => d == null ? '—' : '${fmtDate(d)}, ${two(d.hour)}:${two(d.minute)}';
String fmtMinutes(int m) => '${two(m ~/ 60)}:${two(m % 60)}';

String dueText(DateTime d) {
  final n = daysUntil(d);
  if (n < 0) return '${-n}d overdue';
  if (n == 0) return 'today';
  if (n == 1) return 'tomorrow';
  return 'in ${n}d';
}

Color dueColor(DateTime d) {
  final n = daysUntil(d);
  if (n <= 1) return Px.red;
  if (n <= 3) return Px.orange;
  return Px.blue;
}

bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

class PixelCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  const PixelCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    final border = dark ? Colors.white24 : Px.ink;
    final bg = color ?? (dark ? Px.nightCard : Colors.white);
    return Container(
      margin: const EdgeInsets.fromLTRB(1, 1, 5, 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border, width: 2),
        boxShadow: [BoxShadow(color: border, offset: const Offset(4, 4), blurRadius: 0)],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final double size;
  const Pill(this.text, this.color, {super.key, this.size = 10});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Px.ink, width: 1.5),
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
            fontFamily: 'monospace', fontSize: size, fontWeight: FontWeight.w800, color: Colors.white),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: Row(children: [
        Expanded(
          child: Text(text.toUpperCase(),
              style: const TextStyle(
                  fontFamily: 'monospace', fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: 1.2)),
        ),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String sprite, title, subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  const EmptyState({
    super.key,
    required this.sprite,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          PixelArt(sprite, size: 96),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
          Text(subtitle, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).hintColor)),
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ]),
      ),
    );
  }
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

/// Saves a record and celebrates any badge it unlocks.
Future<void> commit(BuildContext context, AppRecord a) async {
  final s = AppScope.read(context);
  final m = ScaffoldMessenger.of(context);
  await s.saveApp(a);
  for (final b in s.takeFresh()) {
    m.showSnackBar(SnackBar(
      duration: const Duration(seconds: 4),
      content: Row(children: [
        PixelArt(b.sprite, size: 30),
        const SizedBox(width: 12),
        Expanded(child: Text('Badge unlocked: ${b.name}! ${b.cheer}')),
      ]),
    ));
  }
}
