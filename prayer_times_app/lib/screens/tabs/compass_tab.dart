import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:prayer_times_app/core/app_state.dart';
import 'package:prayer_times_app/core/app_theme.dart';
import 'package:prayer_times_app/services/prayer_times_service.dart';
import 'package:prayer_times_app/widgets/moqouta_ui.dart';

class CompassTab extends StatefulWidget {
  const CompassTab({super.key});

  @override
  State<CompassTab> createState() => _CompassTabState();
}

class _CompassTabState extends State<CompassTab> {
  StreamSubscription<CompassEvent>? _heading;
  double? _degrees;
  double? _firstHeading;
  double _swing = 0;

  @override
  void initState() {
    super.initState();
    try {
      _heading = FlutterCompass.events?.listen(
        (event) {
          final heading = event.heading;
          if (heading == null || !mounted) return;
          _firstHeading ??= heading;
          final delta = (heading - _firstHeading!).abs();
          if (delta > _swing) _swing = delta;
          // المحاكي يعيد صفراً ثابتاً. الهاتف الحقيقي يتغير بمجرد الإمساك به.
          if (_swing < 2) return;
          setState(() => _degrees = heading);
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _heading?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final colors = context.mq;
    if (!app.manualLocation && app.gpsPlace == null) {
      return Center(
        child: Text(
          app.gpsError ?? 'جاري تحديد اتجاه القبلة...',
          style: TextStyle(color: colors.muted),
          textAlign: TextAlign.center,
        ),
      );
    }
    final place = app.place;
    final qibla = PrayerTimesService().getQiblaDirection(place.latitude, place.longitude);
    // إن لم تتوفر البوصلة نعرض الحالة المطابقة للصورة: الكعبة أعلى المؤشر.
    final heading = _degrees ?? qibla;
    final aligned = _angleBetween(heading, qibla) <= 12;
    final turn = _angleBetween(heading, qibla);
    final clockwise = _clockwise(heading, qibla);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: CustomPaint(
            painter: _CompassPainter(
              qibla: qibla,
              heading: heading,
              gold: colors.gold,
              text: colors.text,
            ),
          ),
        ),
        GoldCard(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
          child: Column(
            children: [
              Text(
                aligned ? 'أنت باتجاه القبلة' : '${qibla.toStringAsFixed(1)}° من الشمال',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: aligned ? colors.gold : colors.text,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                aligned ? 'تقبل الله صلاتك' : 'أدر الهاتف ${clockwise ? 'يميناً' : 'يساراً'} ${turn.round()}° حتى تلتقي الكعبة بالمؤشر',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: aligned ? colors.text : colors.muted,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              const GoldDivider(starSize: 11),
              const SizedBox(height: 14),
              Text(
                '${bearingName(qibla)} - ${place.name}',
                style: TextStyle(color: colors.text, fontWeight: FontWeight.w600, fontSize: 15),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'لدقة أفضل: أبعد الهاتف عن المعادن وحرّكه على شكل رقم 8 للمعايرة',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.muted, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

double _angleBetween(double from, double to) {
  final delta = ((to - from) % 360 + 360) % 360;
  return delta > 180 ? 360 - delta : delta;
}

bool _clockwise(double from, double to) {
  final delta = ((to - from) % 360 + 360) % 360;
  return delta <= 180;
}

class _CompassPainter extends CustomPainter {
  _CompassPainter({required this.qibla, required this.heading, required this.gold, required this.text});

  final double qibla;
  final double heading;
  final Color gold;
  final Color text;

  static const _face = Color(0xFF0C221C);

  Offset _at(Offset center, double bearing, double radius) {
    final theta = (bearing - heading) * math.pi / 180;
    return Offset(center.dx + radius * math.sin(theta), center.dy - radius * math.cos(theta));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide * 0.40;
    final center = Offset(size.width / 2, size.height / 2);
    final dial = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius + 2,
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF1A4636), Color(0xFF0B1E18), Color(0xFF07140F)],
          stops: [0.0, 0.72, 1],
        ).createShader(dial),
    );

    _ring(canvas, center, radius, gold, 2.4);
    _ring(canvas, center, radius - 8, gold.withValues(alpha: 0.55), 1);
    _ring(canvas, center, radius * 0.58, gold.withValues(alpha: 0.28), 1);

    for (var i = 0; i < 72; i++) {
      final bearing = i * 5.0;
      final cardinal = i % 18 == 0;
      final major = i % 6 == 0;
      final length = cardinal ? 16.0 : (major ? 10.0 : 5.5);
      canvas.drawLine(
        _at(center, bearing, radius - 11),
        _at(center, bearing, radius - 11 - length),
        Paint()
          ..color = cardinal ? gold : gold.withValues(alpha: major ? 0.75 : 0.38)
          ..strokeWidth = cardinal ? 2.2 : (major ? 1.4 : 1)
          ..strokeCap = StrokeCap.round,
      );
    }

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate((qibla - heading) * math.pi / 180);
    canvas.drawPath(
      khatam(Offset.zero, radius * 0.34),
      Paint()
        ..color = gold.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();

    _label(canvas, 'ش', _at(center, 0, radius * 0.74), gold, 18);
    _label(canvas, 'ق', _at(center, 90, radius * 0.74), text, 16);
    _label(canvas, 'ج', _at(center, 180, radius * 0.74), text, 16);
    _label(canvas, 'غ', _at(center, 270, radius * 0.74), text, 16);

    final angle = (qibla - heading) * math.pi / 180;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final needle = Path()
      ..moveTo(0, -radius * 0.50)
      ..lineTo(8.5, 10)
      ..quadraticBezierTo(0, 4, -8.5, 10)
      ..close();
    canvas.drawPath(needle, Paint()..color = gold);
    final tail = Path()
      ..moveTo(0, radius * 0.20)
      ..lineTo(6, -2)
      ..quadraticBezierTo(0, 3, -6, -2)
      ..close();
    canvas.drawPath(tail, Paint()..color = const Color(0xFFD5E0DA));
    canvas.restore();

    canvas.drawCircle(center, 8, Paint()..color = gold);
    canvas.drawCircle(center, 3.5, Paint()..color = _face);
    canvas.drawCircle(
      center,
      8,
      Paint()
        ..color = const Color(0xFF0A1814)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    _kaaba(canvas, _at(center, qibla, radius * 0.50), radius * 0.16);

    final notch = Path()
      ..moveTo(center.dx, center.dy - radius - 2)
      ..lineTo(center.dx - 9, center.dy - radius - 16)
      ..lineTo(center.dx + 9, center.dy - radius - 16)
      ..close();
    canvas.drawPath(notch, Paint()..color = gold);
  }

  void _ring(Canvas canvas, Offset center, double radius, Color color, double width) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
  }

  void _kaaba(Canvas canvas, Offset origin, double width) {
    final height = width * 1.12;
    final rect = Rect.fromCenter(center: origin, width: width, height: height);
    final body = RRect.fromRectAndRadius(rect, const Radius.circular(3));
    canvas.drawRRect(
      body.shift(const Offset(0, 2)),
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF141210));
    canvas.drawRRect(
      body,
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rect.left + width * 0.08, rect.top + height * 0.22, width * 0.84, height * 0.13),
        const Radius.circular(1.5),
      ),
      Paint()..color = gold,
    );
    final door = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(origin.dx, origin.dy + height * 0.16), width: width * 0.28, height: height * 0.28),
      const Radius.circular(2),
    );
    canvas.drawRRect(
      door,
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
  }

  void _label(Canvas canvas, String value, Offset offset, Color color, double fontSize) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(color: color, fontSize: fontSize, fontFamily: 'Cairo', fontWeight: FontWeight.w800),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    painter.paint(canvas, offset - Offset(painter.width / 2, painter.height / 2));
  }

  @override
  bool shouldRepaint(covariant _CompassPainter oldDelegate) {
    return oldDelegate.qibla != qibla || oldDelegate.heading != heading || oldDelegate.gold != gold;
  }
}
