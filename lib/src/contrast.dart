import 'dart:math' as math;
import 'dart:ui';

/// The WCAG contrast ratio of two colors, from 1 (the same) to 21 (black on white).
double contrastRatio(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}
