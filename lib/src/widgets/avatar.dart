import 'package:material_ui/material_ui.dart';
import 'package:flutter_blurhash/flutter_blurhash.dart';
import 'package:interstellar/src/models/image.dart';

class Avatar extends StatelessWidget {
  const new(
    this.image, {
    super.key,
    this.overrideImageProvider,
    this.radius,
    this.borderRadius,
    this.backgroundColor,
  });

  final ImageModel? image;
  final ImageProvider<Object>? overrideImageProvider;
  final double? radius;
  final double? borderRadius;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius != null && borderRadius != null
          ? radius! + borderRadius!
          : radius,
      backgroundColor:
          backgroundColor ??
          (radius == null || borderRadius == null ? Colors.transparent : null),
      child: CircleAvatar(
        backgroundColor: Colors.transparent,
        foregroundImage:
            overrideImageProvider ??
            (image == null ? null : NetworkImage(image!.src)),
        backgroundImage: image == null
            ? const AssetImage('assets/icons/logo.png')
            : (image!.blurHash != null
                  ? BlurHashImage(image!.blurHash!)
                  : null),
        radius: radius,
      ),
    );
  }
}
