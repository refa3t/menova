part of '../anim_step.dart';

/// How a product rolls up into a log (step param `roll`, fractions of the
/// product box): `area` `[x0, y0, x1, y1]` is the sheet that rolls, from its
/// bottom edge to its top; `thickness` the finished log's diameter (of the
/// box height); the optional `log` `[x0, y0, x1, y1]` where the finished log
/// settles (it grows into it), `contents` `[x0, y0, x1, y1]` the part of the
/// product (the filling) seen at its open end, and `sleeve` (`#RRGGBB`) the
/// colour of the paper it is served half wrapped in.
class RollShape {
  const RollShape({
    required this.area,
    required this.thickness,
    this.log,
    this.contents,
    this.sleeve,
  });

  final Rect area;
  final double thickness;
  final Rect? log;
  final Rect? contents;
  final Color? sleeve;

  /// The log as rolling leaves it: across the top of [area].
  Rect get rolled =>
      Rect.fromLTRB(area.left, area.top, area.right, area.top + thickness);

  /// Where the finished log rests.
  Rect get settled => log ?? rolled;

  /// The same roll before it is served (no paper yet).
  RollShape get unwrapped =>
      RollShape(area: area, thickness: thickness, log: log, contents: contents);

  static RollShape? from(Object? raw) {
    if (raw is! Map) return null;
    Rect? rect(Object? v) {
      if (v is! List || v.length != 4 || v.any((x) => x is! num)) return null;
      final n = [for (final x in v) (x as num).toDouble()];
      return Rect.fromLTRB(n[0], n[1], n[2], n[3]);
    }

    final area = rect(raw['area']);
    final thickness = raw['thickness'];
    if (area == null || thickness is! num) return null;
    return RollShape(
      area: area,
      thickness: thickness.toDouble(),
      log: rect(raw['log']),
      contents: rect(raw['contents']),
      sleeve: hexColor(raw['sleeve']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RollShape &&
      other.area == area &&
      other.thickness == thickness &&
      other.log == log &&
      other.contents == contents &&
      other.sleeve == sleeve;

  @override
  int get hashCode => Object.hash(area, thickness, log, contents, sleeve);
}

/// The product rolled into a log, as the steps after the roll show it
/// (served, in its paper when the shape has one).
Widget rolledProduct(AnimStepInput input, RollShape roll, Widget baked) {
  // Rolled, it no longer changes: one image while the steps move it (kept,
  // so it is not laid out, and captured, again every frame).
  final inputs = [
    'rolled',
    roll.settled,
    roll.contents,
    roll.sleeve,
    if (input.lite) 'lite',
  ];
  return Still(
    bleed: input.productRect.shortestSide * 0.1,
    share: input.product,
    inputs: inputs,
    child: Kept(
      inputs: [...inputs, input.product, input.images['back']?.firstOrNull],
      child: RolledLog(
        rect: roll.settled,
        product: baked,
        back: backImage(input),
        contents: roll.contents,
        sleeve: roll.sleeve,
        lite: input.lite,
      ),
    ),
  );
}
