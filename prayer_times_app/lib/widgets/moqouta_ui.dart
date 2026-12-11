import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:prayer_times_app/core/app_theme.dart';

class PatternBackground extends StatelessWidget {
  const PatternBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.mq;
    return Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: colors.background)),
        const Positioned.fill(child: IslamicPattern(strength: 0.26, tileWidth: 220)),
        child,
      ],
    );
  }
}

/// أخضر خط النجمة والأيقونة، وحافة بطاقات المواقيت.
const Color kIconGreen = Color(0xFF2FBF7A);
const Color kCardGreen = Color(0xFF3A9B74);

/// لون خطوط الزخرفة. غيّر هذا السطر فقط.
const Color kPatternColor = ui.Color.fromARGB(255, 145, 155, 58);

class IslamicPattern extends StatefulWidget {
  const IslamicPattern({super.key, this.strength = 0.34, this.tileWidth = 168});

  final double strength;
  final double tileWidth;

  @override
  State<IslamicPattern> createState() => _IslamicPatternState();
}

class _IslamicPatternState extends State<IslamicPattern> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await rootBundle.load('assets/images/geometric_pattern.jpg');
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    if (!mounted) {
      frame.image.dispose();
      return;
    }
    setState(() => _image = frame.image);
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _image == null
          ? null
          : _PatternTilePainter(image: _image!, strength: widget.strength, tileWidth: widget.tileWidth),
      child: const SizedBox.expand(),
    );
  }
}

class _PatternTilePainter extends CustomPainter {
  _PatternTilePainter({required this.image, required this.strength, required this.tileWidth});

  final ui.Image image;
  final double strength;
  final double tileWidth;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 0.045;
    final src = Rect.fromLTWH(
      image.width * inset,
      image.height * inset,
      image.width * (1 - inset * 2),
      image.height * (1 - inset * 2),
    );
    final tileHeight = tileWidth * src.height / src.width;
    // عتبة منخفضة تُبقي قلب الخط فقط، فيصير النقش أخف وخطوطه أرفع.
    final line = (strength * 255).clamp(0, 255).toDouble();
    const core = 62.0;
    final cut = line / (core * 3);
    final paint = Paint()
      ..isAntiAlias = true
      ..filterQuality = FilterQuality.medium
      ..colorFilter = ColorFilter.matrix(<double>[
        0, 0, 0, 0, kPatternColor.r * 255,
        0, 0, 0, 0, kPatternColor.g * 255,
        0, 0, 0, 0, kPatternColor.b * 255,
        -cut, -cut, -cut, 0, line,
      ]);
    for (var y = 0.0; y < size.height + tileHeight; y += tileHeight) {
      for (var x = 0.0; x < size.width + tileWidth; x += tileWidth) {
        canvas.drawImageRect(image, src, Rect.fromLTWH(x, y, tileWidth, tileHeight), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PatternTilePainter oldDelegate) {
    return oldDelegate.image != image || oldDelegate.strength != strength || oldDelegate.tileWidth != tileWidth;
  }
}

/// النجمة الثمانية الإسلامية (مربعان متداخلان) كما في التطبيق السابق.
Path khatam(Offset center, double radius) {
  Path square(double rotation) {
    final path = Path();
    for (var i = 0; i < 4; i++) {
      final angle = rotation + i * math.pi / 2;
      final point = Offset(center.dx + radius * math.cos(angle), center.dy + radius * math.sin(angle));
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    return path;
  }

  return Path.combine(PathOperation.union, square(0), square(math.pi / 4));
}

enum MoqoutaGlyph { fajr, sunrise, dhuhr, asr, maghrib, isha, mosque, compass, bell, globe, speaker }

IconData glyphIcon(MoqoutaGlyph glyph, {bool outlined = true}) {
  switch (glyph) {
    case MoqoutaGlyph.fajr:
      return outlined ? Icons.wb_twilight_outlined : Icons.wb_twilight;
    case MoqoutaGlyph.sunrise:
      return outlined ? Icons.wb_sunny_outlined : Icons.wb_sunny;
    case MoqoutaGlyph.dhuhr:
      return outlined ? Icons.wb_sunny_outlined : Icons.wb_sunny;
    case MoqoutaGlyph.asr:
      return outlined ? Icons.cloud_outlined : Icons.cloud;
    case MoqoutaGlyph.maghrib:
      return outlined ? Icons.water_drop_outlined : Icons.water_drop;
    case MoqoutaGlyph.isha:
      return outlined ? Icons.dark_mode_outlined : Icons.dark_mode;
    case MoqoutaGlyph.mosque:
      return outlined ? Icons.mosque_outlined : Icons.mosque;
    case MoqoutaGlyph.compass:
      return outlined ? Icons.explore_outlined : Icons.explore;
    case MoqoutaGlyph.bell:
      return outlined ? Icons.notifications_outlined : Icons.notifications;
    case MoqoutaGlyph.globe:
      return outlined ? Icons.public_outlined : Icons.public;
    case MoqoutaGlyph.speaker:
      return outlined ? Icons.volume_up_outlined : Icons.volume_up;
  }
}

class StarBadge extends StatelessWidget {
  const StarBadge({
    super.key,
    this.icon,
    this.glyph,
    this.size = 42,
    this.filled = false,
    this.fill,
    this.iconColor,
  });

  final IconData? icon;
  final MoqoutaGlyph? glyph;
  final double size;
  final bool filled;
  final Color? fill;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.mq;
    final mark = iconColor ?? (filled ? const Color(0xFFF6F3EA) : colors.gold);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: StarPainter(
          color: fill ?? colors.gold,
          filled: filled,
          stroke: (size * 0.04).clamp(1.2, 2.0).toDouble(),
        ),
        child: Center(
          child: Icon(
            icon ?? (glyph == null ? Icons.circle : glyphIcon(glyph!, outlined: !filled)),
            size: size * 0.42,
            color: mark,
          ),
        ),
      ),
    );
  }
}

class GlyphIcon extends StatelessWidget {
  const GlyphIcon(this.glyph, {super.key, this.size = 24, required this.color});

  final MoqoutaGlyph glyph;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Icon(glyphIcon(glyph), size: size, color: color);
  }
}

class StarPainter extends CustomPainter {
  StarPainter({required this.color, this.filled = false, this.stroke = 1.3});

  final Color color;
  final bool filled;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final path = khatam(Offset(size.width / 2, size.height / 2), size.width * 0.46);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant StarPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.filled != filled || oldDelegate.stroke != stroke;
  }
}

class GoldCard extends StatelessWidget {
  const GoldCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.emphasized = false});

  final Widget child;
  final EdgeInsets padding;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return OrnamentFrame(padding: padding, emphasized: emphasized, child: child);
  }
}

class OrnamentFrame extends StatelessWidget {
  const OrnamentFrame({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    this.emphasized = false,
    this.color,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsets padding;
  final bool emphasized;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.mq;
    final fill = color ?? colors.card;
    final edge = borderColor ?? kCardGreen;
    return CustomPaint(
      painter: _OrnamentPainter(fill: fill, gold: edge, emphasized: emphasized, drawStroke: false),
      foregroundPainter: _OrnamentPainter(fill: fill, gold: edge, emphasized: emphasized, drawStroke: true),
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: padding + const EdgeInsets.all(_OrnamentPainter.inset),
          child: child,
        ),
      ),
    );
  }
}

class _OrnamentPainter extends CustomPainter {
  const _OrnamentPainter({
    required this.fill,
    required this.gold,
    required this.emphasized,
    required this.drawStroke,
  });

  final Color fill;
  final Color gold;
  final bool emphasized;
  final bool drawStroke;

  static const double inset = 3;
  static const double _radius = 18;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(inset, inset, size.width - inset * 2, size.height - inset * 2);
    if (rect.width <= 0 || rect.height <= 0) return;
    final frame = RRect.fromRectAndRadius(rect, const Radius.circular(_radius));
    if (!drawStroke) {
      canvas.drawRRect(frame, Paint()..color = fill);
      return;
    }

    canvas.drawRRect(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = emphasized ? 1.6 : 1.05
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true
        ..color = gold,
    );

    final bracket = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = emphasized ? 1.35 : 1.05
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true
      ..color = gold;
    const arm = 8.0;
    void corner(Offset elbow, double xDir, double yDir) {
      canvas.drawPath(
        Path()
          ..moveTo(elbow.dx + xDir * arm, elbow.dy)
          ..lineTo(elbow.dx, elbow.dy)
          ..lineTo(elbow.dx, elbow.dy + yDir * arm),
        bracket,
      );
      const d = 1.55;
      final c = Offset(elbow.dx - xDir * 2.15, elbow.dy - yDir * 2.15);
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - d)
          ..lineTo(c.dx + d, c.dy)
          ..lineTo(c.dx, c.dy + d)
          ..lineTo(c.dx - d, c.dy)
          ..close(),
        Paint()..color = gold,
      );
    }

    corner(rect.topLeft, 1, 1);
    corner(rect.topRight, -1, 1);
    corner(rect.bottomLeft, 1, -1);
    corner(rect.bottomRight, -1, -1);
  }

  @override
  bool shouldRepaint(covariant _OrnamentPainter oldDelegate) {
    return oldDelegate.fill != fill ||
        oldDelegate.gold != gold ||
        oldDelegate.emphasized != emphasized ||
        oldDelegate.drawStroke != drawStroke;
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.mq;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(child: Divider(color: colors.gold.withValues(alpha: 0.55))),
          const SizedBox(width: 8),
          const MiniStar(size: 10),
          const SizedBox(width: 8),
          Text(text, style: TextStyle(color: colors.gold, fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(width: 8),
          const MiniStar(size: 10),
          const SizedBox(width: 8),
          Expanded(child: Divider(color: colors.gold.withValues(alpha: 0.55))),
        ],
      ),
    );
  }
}

class MiniStar extends StatelessWidget {
  const MiniStar({super.key, this.size = 10, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: StarPainter(color: color ?? context.mq.gold, filled: true),
    );
  }
}

/// خط ذهبي أفقي بنجمة في الوسط، كما تحت العناوين وداخل بطاقة القبلة.
class GoldDivider extends StatelessWidget {
  const GoldDivider({super.key, this.starSize = 10, this.gap = 10});

  final double starSize;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final gold = context.mq.gold.withValues(alpha: 0.9);
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: gold)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: gap),
          child: MiniStar(size: starSize),
        ),
        Expanded(child: Container(height: 1, color: gold)),
      ],
    );
  }
}

class PrayerTimeTile extends StatelessWidget {
  const PrayerTimeTile({
    super.key,
    required this.name,
    required this.time,
    required this.icon,
    this.badge,
    this.emphasized = false,
  });

  final String name;
  final String time;
  final MoqoutaGlyph icon;
  final String? badge;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final colors = context.mq;
    final coming = badge == 'القادمة';
    final now = badge == 'الآن';
    final timeColor = colors.text;
    final Color badgeFill;
    final Color badgeEdge;
    final Color badgeText;
    if (coming) {
      badgeFill = colors.gold;
      badgeEdge = colors.gold;
      badgeText = const Color(0xFF14261C);
    } else if (now) {
      badgeFill = colors.mint.withValues(alpha: 0.16);
      badgeEdge = colors.mint;
      badgeText = colors.mint;
    } else {
      badgeFill = Colors.transparent;
      badgeEdge = colors.gold;
      badgeText = colors.gold;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: OrnamentFrame(
        emphasized: emphasized,
        borderColor: emphasized ? colors.gold : kCardGreen,
        child: Row(
          children: [
            StarBadge(
              glyph: icon,
              size: 44,
              fill: kIconGreen,
              iconColor: kIconGreen,
            ),
            const SizedBox(width: 10),
            Text(name, style: TextStyle(color: colors.text, fontSize: 18, fontWeight: FontWeight.w700)),
            if (badge != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeFill,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: badgeEdge),
                ),
                child: Text(
                  badge!,
                  style: TextStyle(color: badgeText, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ],
            const Spacer(),
            Text(time, style: TextStyle(color: timeColor, fontSize: 18, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

MoqoutaGlyph prayerGlyph(String name) {
  switch (name) {
    case 'الفجر':
      return MoqoutaGlyph.fajr;
    case 'الشروق':
      return MoqoutaGlyph.sunrise;
    case 'الظهر':
      return MoqoutaGlyph.dhuhr;
    case 'العصر':
      return MoqoutaGlyph.asr;
    case 'المغرب':
      return MoqoutaGlyph.maghrib;
    case 'العشاء':
      return MoqoutaGlyph.isha;
    default:
      return MoqoutaGlyph.dhuhr;
  }
}

Future<T?> showMoqoutaSheet<T>(BuildContext context, {required Widget child}) {
  final colors = context.mq;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: colors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        child: child,
      );
    },
  );
}
