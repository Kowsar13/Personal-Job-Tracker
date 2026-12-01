import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'theme.dart';

const Map<String, Color> _pal = {
  'k': Color(0xFF1B1B2F),
  'w': Color(0xFFFFFFFF),
  'o': Color(0xFFFF9F43),
  'p': Color(0xFFFF7EB6),
  'b': Color(0xFF6C8EF5),
  'y': Color(0xFFFFD93D),
  'r': Color(0xFFE74C3C),
  'g': Color(0xFF6BCB77),
  'n': Color(0xFF9C6B3F),
};

// Sprites are written as the left half and mirrored to keep them symmetric.
List<String> _m(List<String> half) =>
    [for (final r in half) r + r.split('').reversed.join()];

final Map<String, List<String>> kSprites = {
  // avatars
  'cat': _m(['k....', 'kk...', 'kokkk', 'koooo', 'kowko', 'kooop', 'koooo', 'kkooo', '.kkoo', '..kkk']),
  'robot': _m(['....y', '....k', 'kkkkk', 'kbbbb', 'kbwwk', 'kbbbb', 'kbrrr', 'kbbbb', 'kkkkk', '.k...']),
  'frog': _m(['.kk..', 'kwwk.', 'kwkkk', 'kgggg', 'kgggg', 'kgkkk', 'kgggg', '.kggg', '..kkk', '.....']),
  'ghost': _m(['..kkk', '.kwww', 'kwwww', 'kwkww', 'kwkww', 'kwwww', 'kwwww', 'kwwww', 'kwkwk', '.k.k.']),
  'alien': _m(['..kkk', '.kggg', 'kgggg', 'kgggg', 'kkkgg', 'kkkgg', 'kgggg', '.kggg', '..kkg', '...kk']),
  'duck': _m(['..kkk', '.kyyy', 'kyyyy', 'kykyy', 'kyyyy', 'kyooo', 'kyyyy', '.kyyy', '..kkk', '.....']),
  // icons
  'star': _m(['....y', '....y', '...yy', 'yyyyy', '.yyyy', '..yyy', '.yy.y', 'y....']),
  'trophy': _m(['kkkkk', 'kyyyy', 'kyyyy', '.kyyy', '..kyy', '...ky', '..kkk', '.kkkk']),
  'coin': _m(['..kkk', '.kyyy', 'kyyyy', 'kyykk', 'kyyyy', 'kyyyy', '.kyyy', '..kkk']),
  'cal': _m(['kkkkk', 'krrrr', 'kkkkk', 'kwkwk', 'kwwww', 'kwkwk', 'kwwww', 'kkkkk']),
  'smile': _m(['..kkk', '.kyyy', 'kyyyy', 'kykyy', 'kyyyy', 'kykkk', '.kyyy', '..kkk']),
  'heart': _m(['.kkk.', 'krrrk', 'krrrr', 'krrrr', '.krrr', '..krr', '...kr', '....k']),
  'briefcase': _m(['..kkk', '..k..', 'kkkkk', 'knnnn', 'knnnn', 'kkkyy', 'knnnn', 'kkkkk']),
  'shield': _m(['kkkkk', 'kbbbb', 'kbwwb', 'kbwbb', 'kbbbb', '.kbbb', '..kbb', '...kk']),
  'house': _m(['....k', '...kr', '..krr', '.krrr', 'kkkkk', '.kwww', '.kwbk', '.kkkk']),
  'grid': _m(['kkkkk', 'kbbbk', 'kkkkk', 'kwwwk', 'kkkkk', 'kwwwk', 'kkkkk']),
  'gov': _m(['....y', '....k', '..kkk', '.kwww', 'kkkkk', 'kbwbk', 'kbwbk', 'kkkkk']),
};

const List<String> kAvatarSprites = ['cat', 'robot', 'frog', 'ghost', 'alien', 'duck'];
const List<Color> kAvatarBg = [
  Color(0xFFFFE0B2),
  Color(0xFFD7E3FF),
  Color(0xFFD4F5DA),
  Color(0xFFE6E0FF),
  Color(0xFFC9F2E7),
  Color(0xFFFFF3B0),
];

class PixelArt extends StatelessWidget {
  final String name;
  final double size;
  final bool grayscale;
  const PixelArt(this.name, {super.key, this.size = 32, this.grayscale = false});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _PixelPainter(kSprites[name] ?? kSprites['star']!, grayscale),
    );
  }
}

class _PixelPainter extends CustomPainter {
  final List<String> rows;
  final bool gray;
  _PixelPainter(this.rows, this.gray);

  @override
  void paint(Canvas canvas, Size size) {
    final h = rows.length;
    var w = 0;
    for (final r in rows) {
      if (r.length > w) w = r.length;
    }
    final cell = size.width / math.max(w, h);
    final ox = (size.width - w * cell) / 2;
    final oy = (size.height - h * cell) / 2;
    final paint = Paint()..isAntiAlias = false;
    for (var y = 0; y < h; y++) {
      final row = rows[y];
      for (var x = 0; x < row.length; x++) {
        final ch = row[x];
        if (ch == '.') continue;
        var c = _pal[ch];
        if (c == null) continue;
        if (gray) c = ch == 'k' ? const Color(0xFF6B6B80) : const Color(0xFFC4C4D0);
        paint.color = c;
        canvas.drawRect(
            Rect.fromLTWH(ox + x * cell, oy + y * cell, cell + 0.6, cell + 0.6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelPainter old) => old.rows != rows || old.gray != gray;
}

class Avatar extends StatelessWidget {
  final int avatar;
  final String? photo;
  final double size;
  const Avatar({super.key, required this.avatar, this.photo, this.size = 48});

  @override
  Widget build(BuildContext context) {
    final i = avatar % kAvatarSprites.length;
    Widget inner;
    final ph = photo;
    if (ph != null && File(ph).existsSync()) {
      inner = Image.file(File(ph),
          fit: BoxFit.cover, width: size, height: size, filterQuality: FilterQuality.none);
    } else {
      inner = Padding(
        padding: EdgeInsets.all(size * 0.1),
        child: PixelArt(kAvatarSprites[i], size: size * 0.8),
      );
    }
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: kAvatarBg[i],
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Px.ink, width: 2),
      ),
      child: inner,
    );
  }
}
