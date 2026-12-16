import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Maskot kucing interaktif dengan animasi mengambang (Splash) dan
/// animasi menutup mata dengan cakar saat mengetik password (Login/Register).
class CatMascot extends StatefulWidget {
  final double size;
  final bool bobbing;
  final bool coverEyes;
  final bool isSplashStyle;
  final String? speechText;

  const CatMascot({
    super.key,
    this.size = 180,
    this.bobbing = false,
    this.coverEyes = false,
    this.isSplashStyle = false,
    this.speechText,
  });

  @override
  State<CatMascot> createState() => _CatMascotState();
}

class _CatMascotState extends State<CatMascot> with TickerProviderStateMixin {
  late final AnimationController _bobCtrl;
  late final AnimationController _pawCtrl;
  late final Animation<double> _pawAnim;

  @override
  void initState() {
    super.initState();
    _bobCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    );
    if (widget.bobbing) {
      _bobCtrl.repeat(reverse: true);
    }

    _pawCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
      value: widget.coverEyes ? 1.0 : 0.0,
    );
    _pawAnim = CurvedAnimation(
      parent: _pawCtrl,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void didUpdateWidget(covariant CatMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.bobbing != oldWidget.bobbing) {
      if (widget.bobbing) {
        _bobCtrl.repeat(reverse: true);
      } else {
        _bobCtrl.stop();
      }
    }
    if (widget.coverEyes != oldWidget.coverEyes) {
      if (widget.coverEyes) {
        _pawCtrl.forward();
      } else {
        _pawCtrl.reverse();
      }
    }
  }

  @override
  void dispose() {
    _bobCtrl.dispose();
    _pawCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final isDark = AppTheme.isDark(context);

    Widget painterBox = AnimatedBuilder(
      animation: _pawAnim,
      builder: (context, _) {
        return CustomPaint(
          size: Size(widget.size, widget.size * (280 / 300)),
          painter: _CatMascotPainter(
            isDark: isDark,
            isSplashStyle: widget.isSplashStyle,
            pawProgress: _pawAnim.value,
          ),
        );
      },
    );

    if (widget.bobbing && !reduceMotion) {
      painterBox = AnimatedBuilder(
        animation: _bobCtrl,
        builder: (context, child) {
          final dy = -6.0 * math.sin(_bobCtrl.value * math.pi);
          return Transform.translate(offset: Offset(0, dy), child: child);
        },
        child: painterBox,
      );
    }

    if (widget.speechText == null) {
      return SizedBox(
        width: widget.size,
        height: widget.size * (280 / 300),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
          child: painterBox,
        ),
      );
    }

    return SizedBox(
      width: widget.size,
      height: widget.size * (280 / 300),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(16)),
              child: painterBox,
            ),
          ),
          Positioned(
            top: 2,
            left: 0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: widget.coverEyes ? 0.0 : 1.0,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppTheme.sectionColor(context)
                      : AppTheme.mintSagePale,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                  ),
                  border: Border.all(
                    color: isDark
                        ? AppTheme.accentTextColor(context)
                        : AppTheme.textColor(context),
                    width: 2,
                  ),
                ),
                child: Text(
                  widget.speechText!,
                  style: TextStyle(
                    fontFamily: AppTheme.displayFontFamily,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textColor(context),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CatMascotPainter extends CustomPainter {
  final bool isDark;
  final bool isSplashStyle;
  final double pawProgress;

  _CatMascotPainter({
    required this.isDark,
    required this.isSplashStyle,
    required this.pawProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 300.0;
    final sy = size.height / 280.0;
    canvas.save();
    canvas.scale(sx, sy);

    final strokeColor =
        isDark ? const Color(0xFF6FD4C7) : const Color(0xFF152E2B);
    final eyeColor =
        isDark ? const Color(0xFFE2F4F2) : const Color(0xFF152E2B);
    final headFill = isDark
        ? const Color(0xFF132220)
        : (isSplashStyle ? Colors.white : const Color(0xFFEDF7F6));
    final cloakFill =
        isDark ? const Color(0xFFD96B27) : const Color(0xFFE8813A);
    final scarfFill =
        isDark ? const Color(0xFFE8813A) : const Color(0xFFF09352);
    final yellowFill =
        isDark ? const Color(0xFFF0B429) : const Color(0xFFF5CA5C);
    final eyeHighlight =
        isDark ? const Color(0xFF132220) : Colors.white;

    Paint fill(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.fill;

    Paint stroke(Color c, double width) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Jubah Oranye
    final cloak = Path()
      ..moveTo(42, 242)
      ..cubicTo(90, 226, 210, 226, 258, 242)
      ..lineTo(274, 285)
      ..lineTo(26, 285)
      ..close();
    canvas.drawPath(cloak, fill(cloakFill));
    canvas.drawPath(cloak, stroke(strokeColor, 6));

    // Syal Oranye
    final scarf = Path()
      ..moveTo(68, 232)
      ..quadraticBezierTo(150, 250, 232, 232)
      ..quadraticBezierTo(245, 244, 236, 256)
      ..quadraticBezierTo(150, 274, 64, 256)
      ..quadraticBezierTo(55, 244, 68, 232)
      ..close();
    canvas.drawPath(scarf, fill(scarfFill));
    canvas.drawPath(scarf, stroke(strokeColor, 6));

    // Kepala & Telinga Kucing
    final head = Path()
      ..moveTo(68, 236)
      ..cubicTo(30, 212, 22, 158, 38, 114)
      ..cubicTo(41, 105, 45, 98, 49, 92)
      ..cubicTo(38, 52, 46, 14, 72, 9)
      ..cubicTo(89, 5, 107, 18, 118, 33)
      ..lineTo(128, 20)
      ..lineTo(139, 32)
      ..lineTo(150, 15)
      ..lineTo(161, 32)
      ..lineTo(172, 20)
      ..lineTo(182, 33)
      ..cubicTo(193, 18, 211, 5, 228, 9)
      ..cubicTo(254, 14, 262, 52, 251, 92)
      ..cubicTo(255, 98, 259, 105, 262, 114)
      ..cubicTo(278, 158, 270, 212, 232, 236)
      ..cubicTo(190, 256, 110, 256, 68, 236)
      ..close();
    canvas.drawPath(head, fill(headFill));
    canvas.drawPath(head, stroke(strokeColor, 6.5));

    // Dalam Telinga Kuning
    final earLeft = Path()
      ..moveTo(64, 60)
      ..cubicTo(58, 40, 64, 25, 75, 24)
      ..cubicTo(86, 23, 98, 34, 105, 49)
      ..cubicTo(90, 52, 77, 56, 64, 60)
      ..close();
    final earRight = Path()
      ..moveTo(236, 60)
      ..cubicTo(242, 40, 236, 25, 225, 24)
      ..cubicTo(214, 23, 202, 34, 195, 49)
      ..cubicTo(210, 52, 223, 56, 236, 60)
      ..close();
    canvas.drawPath(earLeft, fill(yellowFill));
    canvas.drawPath(earRight, fill(yellowFill));

    // Kumis Samping
    final whiskerPaint = stroke(strokeColor, 6.5);
    canvas.drawLine(const Offset(32, 142), const Offset(52, 146), whiskerPaint);
    canvas.drawLine(const Offset(30, 160), const Offset(50, 162), whiskerPaint);
    canvas.drawLine(const Offset(268, 142), const Offset(248, 146), whiskerPaint);
    canvas.drawLine(const Offset(270, 160), const Offset(250, 162), whiskerPaint);

    // Pipi Kuning
    canvas.drawCircle(const Offset(80, 172), 8, fill(yellowFill));
    canvas.drawCircle(const Offset(220, 172), 8, fill(yellowFill));

    // Alis
    final browPaint = stroke(eyeColor, 6);
    canvas.drawLine(const Offset(116, 110), const Offset(122, 115), browPaint);
    canvas.drawLine(const Offset(184, 110), const Offset(178, 115), browPaint);

    // Mata Kiri & Kanan
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(102, 142), width: 28, height: 32),
      fill(eyeColor),
    );
    canvas.drawLine(
      const Offset(89, 134),
      const Offset(82, 128),
      stroke(eyeColor, 5.5),
    );
    canvas.drawCircle(const Offset(97, 136), 3.2, fill(eyeHighlight));

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(198, 142), width: 28, height: 32),
      fill(eyeColor),
    );
    canvas.drawLine(
      const Offset(211, 134),
      const Offset(218, 128),
      stroke(eyeColor, 5.5),
    );
    canvas.drawCircle(const Offset(193, 136), 3.2, fill(eyeHighlight));

    // Mulut :3
    final mouth = Path()
      ..moveTo(124, 166)
      ..quadraticBezierTo(135, 174, 145, 165)
      ..quadraticBezierTo(150, 161, 155, 165)
      ..quadraticBezierTo(165, 174, 176, 166);
    canvas.drawPath(mouth, stroke(eyeColor, 5.5));

    // Tangan / Cakar Menutup Mata
    if (!isSplashStyle && pawProgress > 0.01) {
      final dy = 165.0 * (1.0 - pawProgress);
      final angle = 4.0 * math.pi / 180.0 * pawProgress;

      // Tangan Kiri (rotasi di poros pangkal bawah agar sejajar dengan tangan kanan)
      canvas.save();
      canvas.translate(105, 285 + dy);
      canvas.rotate(angle);
      canvas.translate(-105, -285);
      final pawLeft = Path()
        ..moveTo(72, 285)
        ..lineTo(76, 126)
        ..cubicTo(78, 102, 126, 102, 130, 126)
        ..lineTo(138, 285)
        ..close();
      canvas.drawPath(pawLeft, fill(headFill));
      canvas.drawPath(pawLeft, stroke(strokeColor, 6.5));
      canvas.drawLine(
        const Offset(94, 110),
        const Offset(94, 124),
        stroke(strokeColor, 4.5),
      );
      canvas.drawLine(
        const Offset(112, 110),
        const Offset(112, 124),
        stroke(strokeColor, 4.5),
      );
      canvas.restore();

      // Tangan Kanan (rotasi di poros pangkal bawah yang simetris)
      canvas.save();
      canvas.translate(195, 285 + dy);
      canvas.rotate(-angle);
      canvas.translate(-195, -285);
      final pawRight = Path()
        ..moveTo(162, 285)
        ..lineTo(170, 126)
        ..cubicTo(174, 102, 222, 102, 224, 126)
        ..lineTo(228, 285)
        ..close();
      canvas.drawPath(pawRight, fill(headFill));
      canvas.drawPath(pawRight, stroke(strokeColor, 6.5));
      canvas.drawLine(
        const Offset(188, 110),
        const Offset(188, 124),
        stroke(strokeColor, 4.5),
      );
      canvas.drawLine(
        const Offset(206, 110),
        const Offset(206, 124),
        stroke(strokeColor, 4.5),
      );
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CatMascotPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.isSplashStyle != isSplashStyle ||
        oldDelegate.pawProgress != pawProgress;
  }
}
