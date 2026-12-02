part of '../anim_step.dart';

/// [child] as first built, kept while [inputs] (all it shows) stay the
/// same: a step builds its widgets afresh every frame, and a part laid out
/// again (a [LayoutBuilder] in it) is painted again, so a [Still] around
/// it would capture it again every frame. Kept, it is neither rebuilt nor
/// laid out again until [inputs] change.
class Kept extends StatefulWidget {
  const Kept({super.key, required this.inputs, required this.child});

  final List<Object?> inputs;
  final Widget child;

  @override
  State<Kept> createState() => _KeptState();
}

class _KeptState extends State<Kept> {
  late Widget _child = widget.child;

  @override
  void didUpdateWidget(Kept oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.inputs, widget.inputs)) _child = widget.child;
  }

  @override
  Widget build(BuildContext context) => _child;
}

/// Whether [Still] keeps its child as an image. Tests turn it off to
/// compare against everything painted afresh each frame.
@visibleForTesting
bool debugStillImages = true;

/// [child], which does not change, painted once into an image (at the
/// device's pixel ratio times [scale], at most 3) and that image drawn from
/// then on: the effects in it (filters, blurs, shader masks, clips) cost
/// once, not every frame, while the transforms and opacity around it
/// animate. Painted again when anything in it changes (an image loading,
/// say), and painted directly when it cannot be captured. [bleed] is room
/// kept around the box for what is drawn beyond it (a soft shadow).
///
/// A change under a layer of its own in [child] (a blur, an opacity) does
/// not reach it: what such a part shows must be in [inputs], which capture
/// it again when they change.
///
/// With [share] (e.g. the product the animation shows), every [Still] with
/// the same [share], [inputs] and size uses one capture: a capture reads
/// the image back from the GPU (slow on the web), so the steps of one
/// sequence capture a part once, not each again. [inputs] must then tell
/// apart everything shared under it.
class Still extends SingleChildRenderObjectWidget {
  const Still({
    super.key,
    this.scale = 1,
    this.bleed = 0,
    this.inputs = const [],
    this.share,
    this.opacity = 1,
    required Widget super.child,
  });

  final double scale;
  final double bleed;
  final List<Object?> inputs;
  final Object? share;

  /// How opaque the image is drawn, without a layer of its own; changing
  /// it does not capture again.
  final double opacity;

  double _ratio(BuildContext context) =>
      min((MediaQuery.maybeDevicePixelRatioOf(context) ?? 1) * scale, 3.0);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStill(_ratio(context), bleed, inputs, share)..opacity = opacity;

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderStill)
        ..ratio = _ratio(context)
        ..bleed = bleed
        ..inputs = inputs
        ..share = share
        ..opacity = opacity;
}

/// What a shared capture is of.
class _StillKey {
  _StillKey(this.inputs, this.area, this.ratio);

  final List<Object?> inputs;
  final Rect area;
  final double ratio;

  @override
  bool operator ==(Object other) =>
      other is _StillKey &&
      other.area == area &&
      other.ratio == ratio &&
      listEquals(other.inputs, inputs);

  @override
  int get hashCode => Object.hash(area, ratio, Object.hashAll(inputs));
}

/// Shared captures by what they are shared with; dropped with it.
final _stills = Expando<Map<_StillKey, ui.Image>>('stills');

/// How many times a [Still] has captured its child (tests count them).
@visibleForTesting
int debugStillCaptures = 0;

class _RenderStill extends RenderProxyBox {
  _RenderStill(this._ratio, this._bleed, this._inputs, this._share);

  double _ratio;
  set ratio(double value) {
    if (value == _ratio) return;
    _ratio = value;
    markNeedsPaint();
  }

  double _bleed;
  set bleed(double value) {
    if (value == _bleed) return;
    _bleed = value;
    markNeedsPaint();
  }

  List<Object?> _inputs;
  set inputs(List<Object?> value) {
    if (listEquals(value, _inputs)) return;
    _inputs = value;
    markNeedsPaint();
  }

  Object? _share;
  set share(Object? value) {
    if (identical(value, _share)) return;
    _share = value;
    markNeedsPaint();
  }

  double _opacity = 1;
  set opacity(double value) {
    final v = value.clamp(0.0, 1.0);
    if (v == _opacity) return;
    _opacity = v;
    // Only how the image is drawn changes: keep it.
    _keep = true;
    markNeedsPaint();
    _keep = false;
  }

  bool _keep = false;

  /// Its own capture (a shared one belongs to the cache).
  ui.Image? _image;
  bool _owned = false;
  Rect? _area;
  bool _failed = false;

  /// Something in it changed since it was captured: not to be shared.
  bool _changed = false;

  void _drop() {
    if (_owned) _image?.dispose();
    _image = null;
    _owned = false;
  }

  @override
  void markNeedsPaint() {
    // Something in it changed (or how it is captured): capture again. The
    // first paint does not count (nothing captured yet).
    if (!_keep) {
      if (_image != null) _changed = true;
      _drop();
    }
    super.markNeedsPaint();
  }

  @override
  void detach() {
    _drop();
    super.detach();
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null || size.isEmpty || _opacity <= 0) return;
    if (_failed || !debugStillImages) {
      if (_opacity >= 1) return super.paint(context, offset);
      context.pushOpacity(offset, (_opacity * 255).round(), super.paint);
      return;
    }
    final area = (Offset.zero & size).inflate(_bleed);
    if (_image == null || _area != area) {
      _drop();
      final share = _share;
      final key = _StillKey(_inputs, area, _ratio);
      final shared = share == null || _changed ? null : (_stills[share] ??= {});
      final cached = shared?[key];
      if (cached != null) {
        _image = cached;
      } else {
        try {
          _image = _capture(area);
        } on Object {
          // Not capturable here: drawn directly from now on.
          _failed = true;
          return super.paint(context, offset);
        }
        if (shared != null) {
          shared[key] = _image!;
        } else {
          _owned = true;
        }
      }
      _area = area;
    }
    final image = _image!;
    context.canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      area.shift(offset),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, _opacity),
    );
  }

  ui.Image _capture(Rect area) {
    debugStillCaptures++;
    final layer = OffsetLayer();
    // ignore: invalid_use_of_protected_member
    final context = PaintingContext(layer, area);
    super.paint(context, Offset.zero);
    // ignore: invalid_use_of_protected_member
    context.stopRecordingIfNeeded();
    try {
      return layer.toImageSync(area, pixelRatio: _ratio);
    } finally {
      layer.dispose();
    }
  }
}
