import 'package:flutter/widgets.dart';

/// Whether the system asks for reduced motion. Depends on this one setting
/// only: a widget reading it does not rebuild on other changes (e.g. the
/// keyboard's insets, every frame it moves).
bool reducedMotionOf(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;
