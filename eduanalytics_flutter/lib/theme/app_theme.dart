import 'package:flutter/material.dart';

/// Bảng màu và Theme đồng bộ với giao diện web EduAnalytics (hỗ trợ sáng/tối).
class EduColors {
  const EduColors._();

  static const Color lightBg = Color(0xFFEEF1F5);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightInk = Color(0xFF14213D);
  static const Color lightMute = Color(0xFF5B6678);
  static const Color lightLine = Color(0xFFD8DEE8);

  static const Color darkBg = Color(0xFF10151F);
  static const Color darkCard = Color(0xFF18202D);
  static const Color darkInk = Color(0xFFE8EDF5);
  static const Color darkMute = Color(0xFF9AA6B8);
  static const Color darkLine = Color(0xFF2B3547);

  static const Color lightCao = Color(0xFFC0392B);
  static const Color lightTb = Color(0xFFD99A06);
  static const Color lightThap = Color(0xFF2F7D5B);
  static const Color lightBar = Color(0xFF14213D);

  static const Color darkCao = Color(0xFFFF6B5B);
  static const Color darkTb = Color(0xFFF0B429);
  static const Color darkThap = Color(0xFF4CC38A);
  static const Color darkBar = Color(0xFF8FB4FF);

  static Color riskColor(String code, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    switch (code) {
      case 'CAO':
        return isDark ? darkCao : lightCao;
      case 'TB':
        return isDark ? darkTb : lightTb;
      default:
        return isDark ? darkThap : lightThap;
    }
  }

  static Color riskForeground(String code) {
    return code == 'TB' ? const Color(0xFF1B1500) : Colors.white;
  }
}

class AppTheme {
  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: EduColors.lightBg,
      colorScheme: const ColorScheme.light(
        primary: EduColors.lightInk,
        surface: EduColors.lightCard,
        onSurface: EduColors.lightInk,
        outline: EduColors.lightLine,
      ),
    );
  }

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: EduColors.darkBg,
      colorScheme: const ColorScheme.dark(
        primary: EduColors.darkBar,
        surface: EduColors.darkCard,
        onSurface: EduColors.darkInk,
        outline: EduColors.darkLine,
      ),
    );
  }
}

/// Thẻ giao diện chuẩn của EduAnalytics (tương thích mọi phiên bản Flutter 3.x).
class EduCard extends StatelessWidget {
  const EduCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      color: isDark ? EduColors.darkCard : EduColors.lightCard,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isDark ? EduColors.darkLine : EduColors.lightLine,
        ),
      ),
      child: child,
    );
  }
}
