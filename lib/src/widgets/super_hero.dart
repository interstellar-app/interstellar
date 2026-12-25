import 'package:material_ui/material_ui.dart';

// Is workaround for having nested hero animations which is disallowed by
// default in flutter but works anyway.
class SuperHero extends Hero {
  const new({
    required super.tag,
    required super.child,
    super.key,
    super.createRectTween,
    super.flightShuttleBuilder,
    super.placeholderBuilder,
    super.transitionOnUserGestures,
  });
}
