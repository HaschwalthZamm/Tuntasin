// Kumpulan komponen UI taktil bergaya Duolingo (tombol, kartu, input kapsul, toggle tema, dan dialog privasi).
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';

/// Tombol taktil 3D dengan efek tekan ke bawah ala Duolingo.
/// Memisahkan layer bayangan bawah (lip) dari surface agar tidak melanggar
/// assertion `border.isUniform` saat memakai `borderRadius`.
class DuoButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final bool isDestructive;
  final bool isLoading;
  final Widget? leading;
  final double borderRadius;

  const DuoButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isPrimary = true,
    this.isDestructive = false,
    this.isLoading = false,
    this.leading,
    this.borderRadius = 999,
  });

  // Membuat state penekanan tombol 3D.
  @override
  State<DuoButton> createState() => _DuoButtonState();
}

// Mengelola status tekan tombol untuk efek bayangan bawah (lip) 3D.
class _DuoButtonState extends State<DuoButton> {
  // Penanda apakah tombol sedang ditekan pengguna.
  bool _pressed = false;

  // Membangun tombol taktil dengan warna, lip bawah, dan indikator loading.
  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.isLoading;
    final isFilled = widget.isPrimary || widget.isDestructive;
    final bg = widget.isDestructive
        ? const Color(0xFFC93B3B)
        : (widget.isPrimary
            ? AppTheme.mintSageDark
            : AppTheme.cardColor(context));
    final borderColor = widget.isDestructive
        ? const Color(0xFF922424)
        : (widget.isPrimary
            ? const Color(0xFF1E5C55)
            : AppTheme.borderColor(context));
    final fg = isFilled ? Colors.white : AppTheme.textColor(context);
    final lip = _pressed ? 1.5 : 4.0;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTap: enabled ? widget.onPressed : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          margin: EdgeInsets.only(top: _pressed ? 2.5 : 0),
          padding: EdgeInsets.only(bottom: lip),
          decoration: BoxDecoration(
            color: enabled ? borderColor : borderColor.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            decoration: BoxDecoration(
              color: enabled ? bg : bg.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: isFilled
                  ? null
                  : Border.all(color: borderColor, width: 2),
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: widget.isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: fg,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.leading != null) ...[
                        widget.leading!,
                        const Gap(10),
                      ],
                      Flexible(
                        child: Text(
                          widget.label,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.displayFontFamily,
                            fontSize: isFilled ? 15 : 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: fg,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Tombol ikon taktil kecil (untuk tombol kembali & toggle tema).
class DuoIconButton extends StatelessWidget {
  final Widget icon;
  final String tooltip;
  final VoidCallback onTap;

  const DuoIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  // Membangun tombol ikon persegi 40x40 lengkap dengan tooltip.
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: DuoCard(
          backgroundColor: AppTheme.bgColor(context),
          borderRadius: 12,
          padding: EdgeInsets.zero,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(child: icon),
          ),
        ),
      ),
    );
  }
}

/// Toggle Light/Dark mode taktil di sudut kanan atas.
class DuoThemeToggle extends StatelessWidget {
  const DuoThemeToggle({super.key});

  // Membangun tombol sakelar tema Terang/Gelap yang terhubung ke ThemeProvider.
  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final isDark = theme.isDark;

    return Semantics(
      button: true,
      label: 'Ganti tema',
      child: InkWell(
        onTap: () => theme.toggle(),
        borderRadius: BorderRadius.circular(14),
        child: DuoCard(
          borderRadius: 14,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                size: 16,
                color: isDark
                    ? const Color(0xFFF0B429)
                    : AppTheme.mintSageDark,
              ),
              const Gap(6),
              Text(
                isDark ? 'Dark' : 'Light',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textColor(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Input kapsul taktil dengan border 2px.
class DuoCapsuleField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final IconData icon;
  final String hintText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? Function(String?)? validator;
  final Widget? trailing;

  const DuoCapsuleField({
    super.key,
    required this.controller,
    required this.icon,
    required this.hintText,
    this.focusNode,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.validator,
    this.trailing,
  });

  // Membangun kolom input teks berbentuk kapsul dengan ikon depan dan validasi.
  @override
  Widget build(BuildContext context) {
    final borderColor = AppTheme.borderColor(context);

    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      autofillHints: autofillHints,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      validator: validator,
      style: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppTheme.textColor(context),
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: AppTheme.inputColor(context),
        hintText: hintText,
        hintStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppTheme.subtextColor(context).withValues(alpha: 0.7),
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 16, right: 10),
          child: Icon(icon, size: 20, color: AppTheme.accentTextColor(context)),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        suffixIcon: trailing,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: borderColor, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: borderColor, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide:
              BorderSide(color: AppTheme.accentTextColor(context), width: 2.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: AppTheme.priorityRed, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: AppTheme.priorityRed, width: 2.2),
        ),
      ),
    );
  }
}

/// Kartu taktil dengan border seragam 2px + lip bawah 3px ala Duolingo.
class DuoCard extends StatelessWidget {
  final Widget child;
  final Color? backgroundColor;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  const DuoCard({
    super.key,
    required this.child,
    this.backgroundColor,
    this.borderColor,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = 18,
  });

  // Membangun kartu berbingkai seragam dengan lip bawah 3px.
  @override
  Widget build(BuildContext context) {
    final border = borderColor ?? AppTheme.borderColor(context);
    return Container(
      padding: const EdgeInsets.only(bottom: 3),
      decoration: BoxDecoration(
        color: border,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: backgroundColor ?? AppTheme.cardColor(context),
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: border, width: 2),
        ),
        child: child,
      ),
    );
  }
}

/// Menampilkan ringkasan Kebijakan Privasi aplikasi dan pengelolaan data pengguna.
Future<void> showPrivacyPolicyDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppTheme.cardColor(ctx),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: AppTheme.borderColor(ctx), width: 2),
      ),
      title: Text(
        'Kebijakan Privasi',
        style: AppTheme.headingStyle(ctx, fontSize: 20),
      ),
      content: SingleChildScrollView(
        child: Text(
          // shortcut: in-app privacy summary until external web URL is hosted for Play Console.
          'Tuntasin menyimpan nama panggilan, alamat email, dan daftar tugas Anda di Firebase Authentication & Cloud Firestore untuk sinkronisasi antar perangkat.\n\n'
          'Kami tidak menjual data Anda atau menampilkan iklan pihak ketiga.\n\n'
          'Anda dapat menghapus seluruh data dan akun secara permanen kapan saja melalui menu Profil > Hapus Akun.',
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            color: AppTheme.subtextColor(ctx),
          ),
        ),
      ),
      actions: [
        DuoButton(
          label: 'Tutup',
          borderRadius: 14,
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ],
    ),
  );
}
