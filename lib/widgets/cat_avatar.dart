// Modul widget avatar kucing beserta pilihan varian dan modal pemilihannya.
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import 'duo_widgets.dart';

// Model data varian avatar kucing (ID dan label tampilan).
class CatAvatarVariant {
  final String id;
  final String label;

  const CatAvatarVariant(this.id, this.label);
}

// Daftar 5 varian avatar kucing yang tersedia untuk profil pengguna.
const List<CatAvatarVariant> kCatAvatarVariants = [
  CatAvatarVariant('hero', 'Penjelajah'),
  CatAvatarVariant('happy', 'Ceria'),
  CatAvatarVariant('focus', 'Fokus'),
  CatAvatarVariant('energetic', 'Semangat'),
  CatAvatarVariant('chill', 'Santai'),
];

// Widget avatar kucing yang menggambar varian terpilih menggunakan CustomPainter.
class CatAvatar extends StatelessWidget {
  final int variantIndex;
  final double size;

  const CatAvatar({
    super.key,
    required this.variantIndex,
    this.size = 40,
  });

  // Membangun kanvas avatar kucing sesuai indeks varian dan tema aktif.
  @override
  Widget build(BuildContext context) {
    final idx = variantIndex.clamp(0, kCatAvatarVariants.length - 1);
    return CustomPaint(
      size: Size.square(size),
      painter: _CatAvatarPainter(
        variantId: kCatAvatarVariants[idx].id,
        isDark: AppTheme.isDark(context),
      ),
    );
  }
}

// Pelukis kanvas vektor untuk masing-masing varian avatar kucing.
class _CatAvatarPainter extends CustomPainter {
  final String variantId;
  final bool isDark;

  _CatAvatarPainter({required this.variantId, required this.isDark});

  // Menggambar bentuk kepala, telinga, dan ekspresi khas sesuai varian.
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 120.0;
    canvas.save();
    canvas.scale(scale, scale);

    final strokeColor =
        isDark ? const Color(0xFF6FD4C7) : const Color(0xFF152E2B);
    final eyeColor =
        isDark ? const Color(0xFFE2F4F2) : const Color(0xFF152E2B);
    final headFill =
        isDark ? const Color(0xFF0D1C1B) : const Color(0xFFEDF7F6);

    // Helper pembuat cat isi dan garis tepi vektor.
    Paint fill(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.fill;

    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Kepala dasar kucing
    final head = Path()
      ..moveTo(22, 98)
      ..cubicTo(8, 86, 6, 62, 14, 44)
      ..cubicTo(10, 26, 14, 10, 26, 8)
      ..cubicTo(34, 6, 42, 12, 47, 19)
      ..lineTo(52, 12)
      ..lineTo(57, 18)
      ..lineTo(60, 10)
      ..lineTo(63, 18)
      ..lineTo(68, 12)
      ..lineTo(73, 19)
      ..cubicTo(78, 12, 86, 6, 94, 8)
      ..cubicTo(106, 10, 110, 26, 106, 44)
      ..cubicTo(114, 62, 112, 86, 98, 98)
      ..cubicTo(80, 108, 40, 108, 22, 98)
      ..close();
    canvas.drawPath(head, fill(headFill));
    canvas.drawPath(head, stroke(strokeColor, 4.5));

    // Dalam telinga kuning
    final earL = Path()
      ..moveTo(22, 30)
      ..cubicTo(20, 20, 23, 14, 28, 14)
      ..cubicTo(33, 14, 38, 19, 41, 26)
      ..close();
    final earR = Path()
      ..moveTo(98, 30)
      ..cubicTo(100, 20, 97, 14, 92, 14)
      ..cubicTo(87, 14, 82, 19, 79, 26)
      ..close();
    canvas.drawPath(earL, fill(const Color(0xFFF5CA5C)));
    canvas.drawPath(earR, fill(const Color(0xFFF5CA5C)));

    switch (variantId) {
      // Ekspresi varian Ceria dengan mata tersenyum dan rona pipi.
      case 'happy':
        final smileEyeL = Path()
          ..moveTo(32, 60)
          ..quadraticBezierTo(40, 50, 48, 60);
        final smileEyeR = Path()
          ..moveTo(72, 60)
          ..quadraticBezierTo(80, 50, 88, 60);
        canvas.drawPath(smileEyeL, stroke(eyeColor, 4.5));
        canvas.drawPath(smileEyeR, stroke(eyeColor, 4.5));
        canvas.drawCircle(
          const Offset(28, 70),
          4.5,
          fill(const Color(0xFFE8813A).withValues(alpha: 0.7)),
        );
        canvas.drawCircle(
          const Offset(92, 70),
          4.5,
          fill(const Color(0xFFE8813A).withValues(alpha: 0.7)),
        );
        final mouth = Path()
          ..moveTo(48, 68)
          ..quadraticBezierTo(60, 84, 72, 68)
          ..close();
        canvas.drawPath(mouth, fill(const Color(0xFFE05252)));
        canvas.drawPath(mouth, stroke(eyeColor, 3));
        break;

      // Ekspresi varian Fokus dengan kacamata bulat.
      case 'focus':
        final glassColor =
            isDark ? const Color(0xFF6FD4C7) : AppTheme.mintSageDark;
        canvas.drawCircle(const Offset(40, 60), 14, stroke(glassColor, 4));
        canvas.drawCircle(const Offset(80, 60), 14, stroke(glassColor, 4));
        canvas.drawLine(
          const Offset(54, 60),
          const Offset(66, 60),
          stroke(glassColor, 4),
        );
        canvas.drawCircle(const Offset(40, 60), 5, fill(eyeColor));
        canvas.drawCircle(const Offset(80, 60), 5, fill(eyeColor));
        final mouth = Path()
          ..moveTo(52, 76)
          ..quadraticBezierTo(60, 80, 68, 76);
        canvas.drawPath(mouth, stroke(eyeColor, 3.5));
        break;

      // Ekspresi varian Semangat dengan ikat kepala oranye.
      case 'energetic':
        final headband = Path()
          ..moveTo(15, 42)
          ..quadraticBezierTo(60, 34, 105, 42)
          ..lineTo(107, 50)
          ..quadraticBezierTo(60, 42, 13, 50)
          ..close();
        canvas.drawPath(headband, fill(const Color(0xFFE8813A)));
        canvas.drawCircle(const Offset(40, 63), 6.5, fill(eyeColor));
        canvas.drawCircle(const Offset(80, 63), 6.5, fill(eyeColor));
        canvas.drawCircle(const Offset(38, 61), 2.2, fill(Colors.white));
        canvas.drawCircle(const Offset(78, 61), 2.2, fill(Colors.white));
        final mouth = Path()
          ..moveTo(49, 74)
          ..quadraticBezierTo(54, 78, 58, 73)
          ..quadraticBezierTo(60, 71, 62, 73)
          ..quadraticBezierTo(66, 78, 71, 74);
        canvas.drawPath(mouth, stroke(eyeColor, 3.5));
        break;

      // Ekspresi varian Santai dengan kacamata hitam.
      case 'chill':
        final shadeColor =
            isDark ? const Color(0xFF6FD4C7) : const Color(0xFF152E2B);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(24, 50, 30, 18),
            const Radius.circular(6),
          ),
          fill(shadeColor),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(66, 50, 30, 18),
            const Radius.circular(6),
          ),
          fill(shadeColor),
        );
        canvas.drawLine(
          const Offset(54, 56),
          const Offset(66, 56),
          stroke(shadeColor, 4),
        );
        final glint = stroke(Colors.white.withValues(alpha: 0.7), 2.5);
        canvas.drawLine(const Offset(30, 54), const Offset(36, 62), glint);
        canvas.drawLine(const Offset(72, 54), const Offset(78, 62), glint);
        final mouth = Path()
          ..moveTo(52, 77)
          ..quadraticBezierTo(62, 81, 70, 75);
        canvas.drawPath(mouth, stroke(eyeColor, 3.5));
        break;

      // Ekspresi default varian Penjelajah dengan syal oranye.
      default: // hero / Penjelajah
        final scarf = Path()
          ..moveTo(28, 96)
          ..quadraticBezierTo(60, 105, 92, 96)
          ..lineTo(88, 105)
          ..quadraticBezierTo(60, 112, 32, 105)
          ..close();
        canvas.drawPath(scarf, fill(const Color(0xFFE8813A)));
        canvas.drawCircle(const Offset(40, 60), 6, fill(eyeColor));
        canvas.drawCircle(const Offset(80, 60), 6, fill(eyeColor));
        canvas.drawCircle(const Offset(31, 72), 3.5, fill(const Color(0xFFF5CA5C)));
        canvas.drawCircle(const Offset(89, 72), 3.5, fill(const Color(0xFFF5CA5C)));
        final mouth = Path()
          ..moveTo(49, 70)
          ..quadraticBezierTo(54, 74, 58, 69)
          ..quadraticBezierTo(60, 67, 62, 69)
          ..quadraticBezierTo(66, 74, 71, 70);
        canvas.drawPath(mouth, stroke(eyeColor, 3.5));
        break;
    }

    canvas.restore();
  }

  // Menentukan ulang gambar kanvas saat varian atau tema berubah.
  @override
  bool shouldRepaint(covariant _CatAvatarPainter oldDelegate) {
    return oldDelegate.variantId != variantId || oldDelegate.isDark != isDark;
  }
}

/// Modal Bottom Sheet untuk memilih salah satu dari 5 varian maskot kucing.
class CatAvatarPickerSheet extends StatelessWidget {
  const CatAvatarPickerSheet({super.key});

  // Membuka bottom sheet pemilih avatar kucing.
  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CatAvatarPickerSheet(),
    );
  }

  // Membangun tata letak bottom sheet berisi grid pilihan varian avatar.
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final selectedIdx =
        auth.avatarColorIndex.clamp(0, kCatAvatarVariants.length - 1);

    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.cardColor(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border(
              top: BorderSide(color: AppTheme.borderColor(context), width: 4),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Garis pegangan di bagian atas bottom sheet.
              Center(
                child: Container(
                  width: 44,
                  height: 6,
                  decoration: BoxDecoration(
                    color: AppTheme.borderColor(context),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const Gap(12),
              // Header judul modal dan tombol tutup.
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pilih Avatar Kucing',
                      style: AppTheme.headingStyle(context, fontSize: 20),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      color: AppTheme.subtextColor(context),
                    ),
                  ),
                ],
              ),
              Text(
                'Pilih salah satu dari 5 gaya maskot kucing favoritmu.',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.subtextColor(context),
                ),
              ),
              const Gap(16),
              // Grid pilihan 5 varian avatar kucing.
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: kCatAvatarVariants.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.95,
                ),
                itemBuilder: (ctx, i) {
                  final selected = i == selectedIdx;
                  final variant = kCatAvatarVariants[i];
                  return InkWell(
                    onTap: () => auth.updateAvatarColor(i),
                    borderRadius: BorderRadius.circular(16),
                    child: DuoCard(
                      padding: const EdgeInsets.all(8),
                      borderRadius: 16,
                      backgroundColor: selected
                          ? (AppTheme.isDark(ctx)
                              ? AppTheme.sectionColor(ctx)
                              : AppTheme.mintSagePale)
                          : AppTheme.inputColor(ctx),
                      borderColor: selected
                          ? AppTheme.accentTextColor(ctx)
                          : AppTheme.borderColor(ctx),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppTheme.cardColor(ctx),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppTheme.borderColor(ctx),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: CatAvatar(variantIndex: i, size: 38),
                          ),
                          const Gap(6),
                          Text(
                            variant.label,
                            style: TextStyle(
                              fontFamily: AppTheme.displayFontFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? AppTheme.accentTextColor(ctx)
                                  : AppTheme.textColor(ctx),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const Gap(18),
              // Tombol konfirmasi untuk menerapkan avatar yang dipilih.
              DuoButton(
                label: 'Gunakan Avatar Ini',
                borderRadius: 16,
                onPressed: () {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Avatar ${kCatAvatarVariants[selectedIdx].label} diterapkan!',
                      ),
                      backgroundColor: AppTheme.mintSageDark,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
