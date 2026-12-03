import 'package:material_ui/material_ui.dart';

/// Palette de couleurs de la Suite Campus UMP Oujda.
class UmpCampusColors {
  UmpCampusColors._();

  static const Color darkBrown = Color(0xFF3B1E0E);
  static const Color darkBrownSurface = Color(0xFF4B2916);
  static const Color darkBrownBorder = Color(0xFF66402B);
  static const Color accentOrange = Color(0xFFA6531C);
  static const Color accentTeal = Color(0xFF3898A8);
  static const Color pageBackground = Color(0xFFF7F3EE);
  static const Color cardBorder = Color(0xFFEAE3DA);
  static const Color iconBadgeBg = Color(0xFFF3EAE3);
  static const Color textPrimary = Color(0xFF1F1612);
  static const Color textMuted = Color(0xFF6F635B);
  static const Color goldText = Color(0xFF9E5A21);
}

/// Emblème géométrique losange de l'Université Mohammed Premier Oujda.
class UmpDiamondLogo extends StatelessWidget {
  const UmpDiamondLogo({
    super.key,
    this.size = 110,
    this.showUniversityName = true,
  });

  final double size;
  final bool showUniversityName;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _UmpDiamondPainter(),
          ),
        ),
        if (showUniversityName) ...[
          const SizedBox(height: 12),
          const Text(
            'جامعة محمد الأول بوجدة',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: UmpCampusColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'UNIVERSITÉ MOHAMMED PREMIER OUJDA',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: UmpCampusColors.textPrimary,
            ),
          ),
        ],
      ],
    );
  }
}

class _UmpDiamondPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final half = size.width * 0.44;

    final outerPath = Path()
      ..moveTo(center.dx, center.dy - half)
      ..lineTo(center.dx + half, center.dy)
      ..lineTo(center.dx, center.dy + half)
      ..lineTo(center.dx - half, center.dy)
      ..close();

    final fillPaint = Paint()
      ..color = const Color(0xFF8B4C2B)
      ..style = PaintingStyle.fill;
    canvas.drawPath(outerPath, fillPaint);

    final innerLinePaint = Paint()
      ..color = Colors.white
      ..strokeWidth = size.width * 0.035
      ..style = PaintingStyle.stroke;

    // Motifs géométriques internes inspirés de la calligraphie koufique
    final innerHalf = half * 0.62;
    final innerRect = Path()
      ..moveTo(center.dx, center.dy - innerHalf)
      ..lineTo(center.dx + innerHalf, center.dy)
      ..lineTo(center.dx, center.dy + innerHalf)
      ..lineTo(center.dx - innerHalf, center.dy)
      ..close();
    canvas.drawPath(innerRect, innerLinePaint);

    canvas.drawLine(
      Offset(center.dx, center.dy - half * 0.85),
      Offset(center.dx, center.dy + half * 0.85),
      innerLinePaint,
    );
    canvas.drawLine(
      Offset(center.dx - half * 0.55, center.dy),
      Offset(center.dx + half * 0.55, center.dy),
      innerLinePaint,
    );

    final coreDotPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, size.width * 0.06, coreDotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
