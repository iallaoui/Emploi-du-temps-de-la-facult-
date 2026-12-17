import 'package:material_ui/material_ui.dart';

class UmpCampusColors {
  UmpCampusColors._();

  static const Color darkBrown = Color(0xFF32170C);
  static const Color darkBrownSurface = Color(0xFF4A2818);
  static const Color darkBrownBorder = Color(0xFF66402B);
  static const Color accentOrange = Color(0xFFA6531C);
  static const Color accentTeal = Color(0xFF119B91);
  static const Color pageBackground = Color(0xFFF7F4F1);
  static const Color cardBorder = Color(0xFFE8DED6);
  static const Color iconBadgeBg = Color(0xFFF3ECE6);
  static const Color textPrimary = Color(0xFF321B11);
  static const Color textMuted = Color(0xFF76685F);
}

class UmpCampusMark extends StatelessWidget {
  const UmpCampusMark({super.key, this.size = 92});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.2),
      child: Image.asset(
        'assets/logo/app_icon.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        semanticLabel: 'Logo Emploi du temps',
      ),
    );
  }
}
