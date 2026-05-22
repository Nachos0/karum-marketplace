import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color bg        = Color(0xFFF4F1EC);
  static const Color surface   = Color(0xFFFFFFFF);
  static const Color surface2  = Color(0xFFF4F1EC);
  static const Color surface3  = Color(0xFFEFEBE3);
  static const Color ink       = Color(0xFF14120F);
  static const Color ink2      = Color(0xFF3A352C);
  static const Color ink3      = Color(0xFF7A7264);
  static const Color ink4      = Color(0xFFA89E8E);
  static const Color line      = Color(0xFFE8E2D4);
  static const Color line2     = Color(0xFFF0EAD8);
  static const Color brand     = Color(0xFFB85A2C);
  static const Color brand2    = Color(0xFF9A4A21);
  static const Color brand3    = Color(0xFF7A3818);
  static const Color brandTint = Color(0xFFFBEFE3);
  static const Color brandSoft = Color(0xFFF3E0D2);
  static const Color green     = Color(0xFF177348);
  static const Color greenSoft = Color(0xFFDCEDE2);
  static const Color amber     = Color(0xFFA6691A);
  static const Color amberSoft = Color(0xFFF4E4C8);
  static const Color red       = Color(0xFFA4221E);
  static const Color redSoft   = Color(0xFFF1D6D3);
  static const Color blue      = Color(0xFF1F5FCF);
  static const Color blueSoft  = Color(0xFFDDE7FA);
  static const Color gold      = Color(0xFFC28B2D);

  static TextStyle cairo({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
    Color color = ink,
    double? height,
    double? letterSpacing,
  }) =>
      GoogleFonts.cairo(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      );

  static TextStyle mono({
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w400,
    Color color = ink,
    double? height,
    double? letterSpacing,
  }) =>
      GoogleFonts.ibmPlexMono(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      );

  static ThemeData get theme {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: brand,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: bg,
      useMaterial3: true,
    );
    return base.copyWith(
      textTheme: GoogleFonts.cairoTextTheme(base.textTheme).apply(
        bodyColor: ink,
        displayColor: ink,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
    );
  }
}

String arnFormat(num n) {
  const map = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return n.toString().replaceAllMapped(
    RegExp(r'[0-9]'),
    (m) => map[int.parse(m.group(0)!)],
  );
}

String fmtIQD(num n) {
  final s = n.toInt().toString();
  final buf = StringBuffer();
  final len = s.length;
  for (int i = 0; i < len; i++) {
    if (i > 0 && (len - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return arnFormat(0).replaceAll('٠', '') + buf.toString().replaceAllMapped(
    RegExp(r'[0-9,]'),
    (m) {
      if (m.group(0) == ',') return '٬';
      const map = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
      return map[int.parse(m.group(0)!)];
    },
  );
}
