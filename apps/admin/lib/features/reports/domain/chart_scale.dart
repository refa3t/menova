import 'dart:math';

/// A clean scale reaching [peak] (piasters): the smallest step of 1, 2,
/// 2.5 or 5 times a power of ten (a pound at least) that gets there in at
/// most five steps, and the number of steps. An empty period gets four
/// steps of 100 pounds.
(int step, int steps) chartScale(int peak) {
  final pounds = peak / 100;
  if (pounds <= 0) return (100 * 100, 4);
  var magnitude = max(1.0, pow(10, (log(pounds / 5) / ln10).floor()) * 1.0);
  for (;;) {
    for (final m in const [1, 2, 2.5, 5]) {
      final step = m * magnitude;
      final n = (pounds / step).ceil();
      if (n <= 5) return ((step * 100).round(), max(1, n));
    }
    magnitude *= 10;
  }
}
