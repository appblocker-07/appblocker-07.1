import 'package:flutter/painting.dart';

/// The FocusGuard color system.
///
/// Nothing opaque is ever painted on top of the animated background except for
/// text and icons: every surface (card, button, nav bar, pill) is built from
/// the translucent glass tokens below.
abstract final class AppColors {
  // ---------------------------------------------------------------------------
  // Canvas — the dark gradient that sits underneath the moving blobs.
  // ---------------------------------------------------------------------------
  static const Color canvasTop = Color(0xFF0B1026);
  static const Color canvasMid = Color(0xFF131033);
  static const Color canvasBottom = Color(0xFF05060F);

  // ---------------------------------------------------------------------------
  // Blobs — the color that the glass gets to refract.
  // ---------------------------------------------------------------------------
  static const Color blobBlue = Color(0xFF2563EB);
  static const Color blobIndigo = Color(0xFF4F46E5);
  static const Color blobPurple = Color(0xFF9333EA);
  static const Color blobPink = Color(0xFFEC4899);

  // ---------------------------------------------------------------------------
  // Glass tokens.
  // ---------------------------------------------------------------------------

  /// White at 15% — the fill of every glass surface.
  static const Color glassFill = Color(0x26FFFFFF);

  /// White at 35% — the 1px hairline that draws the edge of the glass.
  static const Color glassStroke = Color(0x59FFFFFF);

  /// The specular highlight that catches the top edge.
  static const Color glassHighlight = Color(0xFFFFFFFF);

  /// The soft shadow that curls in from the edges of the glass.
  static const Color glassInnerShadow = Color(0x40000000);

  /// Opacity of [glassFill] (white @ 15%).
  static const double glassFillOpacity = 0.15;

  /// Opacity of [glassStroke] (white @ 35%).
  static const double glassStrokeOpacity = 0.35;

  /// Backdrop blur sigma used by every glass surface.
  static const double glassBlurSigma = 20;

  /// Corner radius of cards, buttons and sheets.
  static const double glassRadius = 28;

  // ---------------------------------------------------------------------------
  // Text — white only, stepped by opacity.
  // ---------------------------------------------------------------------------
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xB3FFFFFF); // 70%
  static const Color textTertiary = Color(0x8AFFFFFF); // 54%
  static const Color textQuaternary = Color(0x59FFFFFF); // 35%

  // ---------------------------------------------------------------------------
  // Accents.
  // ---------------------------------------------------------------------------
  static const Color accent = Color(0xFF7C8CFF);
  static const Color accentBright = Color(0xFF9DB0FF);
  static const Color success = Color(0xFF34D399);
  static const Color warning = Color(0xFFFBBF24);
  static const Color danger = Color(0xFFFB7185);

  // ---------------------------------------------------------------------------
  // Gradients.
  // ---------------------------------------------------------------------------
  static const LinearGradient background = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[canvasTop, canvasMid, canvasBottom],
  );

  /// Specular sheen used by the liquid-glass nav bar and by [GlassSurface].
  static const LinearGradient specular = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0x66FFFFFF), Color(0x14FFFFFF), Color(0x00FFFFFF)],
    stops: <double>[0.0, 0.45, 1.0],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[accentBright, blobPurple],
  );

  static const LinearGradient barGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[accentBright, Color(0xCC9333EA)],
  );
}
