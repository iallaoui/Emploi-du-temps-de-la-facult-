import 'package:flutter/widgets.dart';

/// Logo de l'application « Emploi du temps » dessiné en code (aucun fichier image requis).
///
/// Utilisation :
///   const AppLogo(size: 96)                    // icône seule
///   const AppLogo(size: 96, showName: true)    // icône + nom sous le logo
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 96,
    this.showName = false,
    this.nameColor = const Color(0xFF1F3A5F),
  });

  final double size;
  final bool showName;
  final Color nameColor;

  @override
  Widget build(BuildContext context) {
    final icon = SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _LogoPainter()),
    );

    if (!showName) {
      return Semantics(label: 'Logo Emploi du temps', child: icon);
    }

    return Semantics(
      label: 'Logo Emploi du temps',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          SizedBox(height: size * 0.12),
          Text(
            'Emploi du temps',
            style: TextStyle(
              fontSize: size * 0.17,
              fontWeight: FontWeight.w700,
              color: nameColor,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  static const _navy = Color(0xFF1F3A5F);
  static const _blue = Color(0xFF2F5C99);
  static const _orange = Color(0xFFF58518);
  static const _light = Color(0xFFD6E4F7);
  static const _teal = Color(0xFF2BB3A0);
  static const _white = Color(0xFFFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    // Tout est dessiné dans un repère 1024 x 1024 puis mis à l'échelle.
    canvas.save();
    canvas.scale(size.width / 1024, size.height / 1024);

    RRect rrect(double x, double y, double w, double h, double r) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r));

    // Fond dégradé
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_blue, _navy],
      ).createShader(const Rect.fromLTWH(0, 0, 1024, 1024));
    canvas.drawRRect(rrect(0, 0, 1024, 1024, 230), bgPaint);

    // Ombre + carte du calendrier
    canvas.drawRRect(
        rrect(212, 262, 600, 560, 70), Paint()..color = const Color(0x2E000000));
    final card = rrect(212, 250, 600, 560, 70);
    canvas.drawRRect(card, Paint()..color = _white);

    // En-tête orange (clippé aux coins arrondis de la carte)
    canvas.save();
    canvas.clipRRect(card);
    canvas.drawRect(
        const Rect.fromLTWH(212, 250, 600, 140), Paint()..color = _orange);
    canvas.restore();

    // Anneaux
    for (final cx in const [360.0, 664.0]) {
      canvas.drawRRect(rrect(cx - 22, 200, 44, 110, 22), Paint()..color = _white);
    }

    // Grille de 3 x 3 cases (la case centrale = « aujourd'hui »)
    for (final y in const [455.0, 565.0, 675.0]) {
      for (final x in const [312.0, 462.0, 612.0]) {
        final highlighted = y == 565.0 && x == 462.0;
        canvas.drawRRect(rrect(x, y, 100, 80, 18),
            Paint()..color = highlighted ? _navy : _light);
      }
    }

    // Badge horloge
    const center = Offset(790, 775);
    canvas.drawCircle(center, 137, Paint()..color = _white);
    canvas.drawCircle(center, 125, Paint()..color = _teal);
    canvas.drawCircle(
      center,
      80,
      Paint()
        ..color = _white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14,
    );
    final hand = Paint()
      ..color = _white
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, const Offset(790, 715), hand);
    canvas.drawLine(center, const Offset(835, 775), hand);
    canvas.drawCircle(center, 10, Paint()..color = _white);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
