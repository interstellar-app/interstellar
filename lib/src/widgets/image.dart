import 'dart:math';

import 'package:auto_route/auto_route.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter_blurhash/flutter_blurhash.dart';
import 'package:interstellar/src/controller/controller.dart';
import 'package:interstellar/src/controller/router.gr.dart';
import 'package:interstellar/src/models/image.dart';
import 'package:interstellar/src/utils/share.dart';
import 'package:interstellar/src/utils/utils.dart';
import 'package:interstellar/src/widgets/blur.dart';
import 'package:interstellar/src/widgets/loading_button.dart';
import 'package:interstellar/src/widgets/super_hero.dart';
import 'package:interstellar/src/widgets/wrapper.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class AdvancedImage extends StatelessWidget {
  const new(
    this.image, {
    super.key,
    this.fit = BoxFit.contain,
    this.openTitle,
    this.enableBlur = false,
    this.hero,
  });

  final ImageModel image;
  final BoxFit fit;
  final String? openTitle;
  final bool enableBlur;
  final String? hero;

  static String getHeroTag() {
    final rng = Random();
    const tagLength = 64;
    return String.fromCharCodes(
      List.generate(tagLength, (index) => rng.nextInt(33) + 89),
    );
  }

  @override
  Widget build(BuildContext context) {
    final blurHashSizeFactor = image.blurHash == null
        ? null
        : sqrt(1080 / (image.blurHashWidth! * image.blurHashHeight!));

    final tag = hero ?? image.toString();

    return Wrapper(
      shouldWrap: openTitle != null,
      parentBuilder: (child) => SuperHero(
        tag: tag,
        child: GestureDetector(
          onTap: () => context.router.push(
            AdvancedImageRoute(image: image, title: openTitle!, hero: tag),
          ),
          child: child,
        ),
      ),
      child: Wrapper(
        shouldWrap: enableBlur,
        parentBuilder: Blur.new,
        child: Stack(
          alignment: Alignment.center,
          fit: StackFit.passthrough,
          children: [
            ExtendedImage.network(
              image.src,
              fit: fit,
              borderRadius: BorderRadius.circular(15),
              shape: BoxShape.rectangle,
              enableSlideOutPage: true,
              heroBuilderForSlidingPage: (child) {
                return SuperHero(tag: tag, child: child);
              },
              mode: openTitle != null
                  ? ExtendedImageMode.none
                  : ExtendedImageMode.gesture,
              loadStateChanged: (state) {
                if (state.extendedImageLoadState == LoadState.loading) {
                  if (image.blurHash != null) {
                    return ExtendedImage(
                      fit: fit,
                      borderRadius: BorderRadius.circular(15),
                      shape: BoxShape.rectangle,
                      image: BlurHashImage(
                        image.blurHash!,
                        decodingHeight:
                            (blurHashSizeFactor! * image.blurHashHeight!)
                                .ceil(),
                        decodingWidth:
                            (blurHashSizeFactor * image.blurHashWidth!).ceil(),
                      ),
                      enableSlideOutPage: true,
                    );
                  } else if (image.blurHashWidth != null &&
                      image.blurHashHeight != null) {
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final inputSize = Size(
                          image.blurHashWidth!.toDouble(),
                          image.blurHashHeight!.toDouble(),
                        );
                        final outputSize = Size(
                          constraints.maxWidth,
                          constraints.maxHeight,
                        );
                        final size = applyBoxFit(
                          fit,
                          inputSize,
                          outputSize,
                        ).destination;
                        return SizedBox(
                          height: size.height,
                          width: size.width,
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      },
                    );
                  }
                } else if (state.extendedImageLoadState == LoadState.failed) {
                  context.read<AppController>().logger.w(
                    'Image failed to load: ${image.src}',
                  );
                }
                return null;
              },
            ),
          ],
        ),
      ),
      // ),
    );
  }
}

@RoutePage()
class AdvancedImagePage extends StatefulWidget {
  const new(
    this.image, {
    required this.title,
    super.key,
    this.hero,
    this.fit = BoxFit.contain,
  });

  final ImageModel image;
  final String title;
  final String? hero;
  final BoxFit fit;

  @override
  State<AdvancedImagePage> createState() => _AdvancedImagePageState();
}

class _AdvancedImagePageState extends State<AdvancedImagePage> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    const shadows = <Shadow>[Shadow(blurRadius: 1, offset: Offset(0, 1))];

    final titleStyle = Theme.of(context).textTheme.titleLarge!
        .copyWith(shadows: shadows);

    return MaterialUiCompatibilityBridge(
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: Text(widget.title, style: titleStyle),
          iconTheme: const IconThemeData(color: Colors.white, shadows: shadows),
          backgroundColor: Colors.transparent,
          actions: [
            LoadingIconButton(
              onPressed: () async {
                await downloadFile(
                  context,
                  Uri.parse(widget.image.src),
                  widget.image.src.split('/').last,
                  defaultDir: context.read<AppController>().defaultDownloadDir,
                );
              },
              onLongPress: () async {
                await downloadFile(
                  context,
                  Uri.parse(widget.image.src),
                  widget.image.src.split('/').last,
                );
              },
              icon: const Icon(Symbols.download_rounded),
            ),
            if (!PlatformIs.linux)
              LoadingIconButton(
                onPressed: () async => shareFile(
                  Uri.parse(widget.image.src),
                  widget.image.src.split('/').last,
                ),
                icon: const Icon(Symbols.share_rounded),
              ),
          ],
        ),
        body: Stack(
          children: [
            Positioned.fill(
              child: ExtendedImageSlidePage(
                child: SafeArea(
                  child: AdvancedImage(
                    widget.image,
                    hero: widget.hero,
                    fit: widget.fit,
                  ),
                ),
              ),
            ),
            if (widget.image.altText != null)
              Align(
                alignment: Alignment.bottomRight,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: TextButton(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text(l(context).altText),
                          content: Text(widget.image.altText!),
                          actions: [
                            OutlinedButton(
                              onPressed: () => context.router.pop(),
                              child: Text(l(context).close),
                            ),
                          ],
                        ),
                      ),
                      child: const Text('ALT', style: TextStyle(fontSize: 20)),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ImageGallery extends StatefulWidget {
  const new(
    this.images, {
    this.fit = BoxFit.contain,
    this.openTitle,
    this.enableBlur = false,
    this.hero,
    super.key,
  });

  final List<ImageModel> images;
  final BoxFit fit;
  final String? openTitle;
  final bool enableBlur;
  final String? hero;

  @override
  State<ImageGallery> createState() => _ImageGalleryState();
}

class _ImageGalleryState extends State<ImageGallery> {
  int _currentIndex = 0;

  bool get _hasPrev => _currentIndex > 0;
  bool get _hasNext => _currentIndex < widget.images.length - 1;

  void _switch(int index) {
    if (index >= widget.images.length || index < 0) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onHorizontalDragEnd: (details) {
      if (details.velocity.pixelsPerSecond.dx > 10) {
        _switch(_currentIndex - 1);
      } else if (details.velocity.pixelsPerSecond.dx < -10) {
        _switch(_currentIndex + 1);
      }
    },
    child: Stack(
      alignment: Alignment.center,
      children: [
        AnimatedSwitcher(
          duration: Durations.long1,
          child: IndexedStack(
            key: ValueKey(_currentIndex),
            index: _currentIndex,
            alignment: Alignment.center,
            children: widget.images
                .map(
                  (i) => AdvancedImage(
                    i.copyWith(blurHashHeight: 100),
                    openTitle: widget.openTitle,
                    fit: widget.fit,
                    enableBlur: widget.enableBlur,
                    hero: AdvancedImage.getHeroTag(),
                  ),
                )
                .toList(),
          ),
        ),
        if (_hasPrev)
          Positioned(
            left: 8,
            child: IconButton(
              icon: const Icon(Symbols.arrow_left_rounded),
              onPressed: () => _switch(_currentIndex - 1),
            ),
          ),
        if (_hasNext)
          Positioned(
            right: 8,
            child: IconButton(
              icon: const Icon(Symbols.arrow_right_rounded),
              onPressed: () => _switch(_currentIndex + 1),
            ),
          ),
      ],
    ),
  );
}
