import 'package:flutter_markdown_plus/flutter_markdown_plus.dart' as mdf;
import 'package:interstellar/src/controller/controller.dart';
import 'package:interstellar/src/controller/server.dart';
import 'package:interstellar/src/models/image.dart';
import 'package:interstellar/src/utils/ap_urls.dart';
import 'package:interstellar/src/widgets/image.dart';
import 'package:interstellar/src/widgets/markdown/markdown_config_share.dart';
import 'package:interstellar/src/widgets/markdown/markdown_hashtag.dart';
import 'package:interstellar/src/widgets/markdown/markdown_mention.dart';
import 'package:interstellar/src/widgets/markdown/markdown_spoiler.dart';
import 'package:interstellar/src/widgets/markdown/markdown_subscript_superscript.dart';
import 'package:interstellar/src/widgets/markdown/markdown_video.dart';
import 'package:interstellar/src/widgets/open_webpage.dart';
import 'package:interstellar/src/widgets/video.dart';
import 'package:interstellar/src/utils/instances.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class Markdown extends StatelessWidget {
  const new(
    this.data,
    this.originInstance, {
    this.themeData,
    this.nsfw = false,
    super.key,
  });

  final String data;
  final String originInstance;
  final ThemeData? themeData;
  final bool nsfw;

  @override
  Widget build(BuildContext context) {
    return MaterialUiCompatibilityBridge(
      child: mdf.MarkdownBody(
        data: data,
        // styleSheet:
        //     mdf.MarkdownStyleSheet.fromTheme(themeData ?? Theme.of(context))
        //         .merge(
        //           mdf.MarkdownStyleSheet(
        //             blockquoteDecoration: BoxDecoration(
        //               color: Colors.blue.shade500.withAlpha(50),
        //               borderRadius: BorderRadius.circular(2),
        //             ),
        //           ),
        //         ),
        onTapLink: (text, href, title) async {
          if (href != null) {
            openWebpageSecondary(context, Uri.parse(href));
          }
        },
        imageBuilder: (uri, title, alt) {
          if (uri.path.split('.').last == 'mp4') {
            return VideoPlayer(uri, enableBlur: nsfw);
          }
          return AdvancedImage(
            ImageModel(
              src: uri.toString(),
              altText: alt,
              blurHash: null,
              blurHashWidth: null,
              blurHashHeight: null,
            ),
          ),
      onTapLink: (text, href, title) async {
        if (href != null) {
          final isKnownInstance = knownInstances[Uri.parse(href).host];
          if (!context.mounted) return;
          if (isKnownInstance != null) {
            if (await navigateApObject(context, href)) return;
          }
          if (!context.mounted) return;
          openWebpageSecondary(context, Uri.parse(href));
        }
      },
      imageBuilder: (uri, title, alt) {
        if (uri.path.split('.').last == 'mp4') {
          return VideoPlayer(uri, enableBlur: nsfw);
        }
        return AdvancedImage(
          ImageModel(
            src: uri.toString(),
            altText: alt,
            blurHash: null,
            blurHashWidth: null,
            blurHashHeight: null,
          ),
          openTitle: title ?? '',
          fit: BoxFit.scaleDown,
          enableBlur: nsfw,
        );
      },
      inlineSyntaxes: [
        SubscriptMarkdownSyntax(),
        SuperscriptMarkdownSyntax(),
        MentionMarkdownSyntax(),
        VideoMarkdownSyntax(),
        YoutubeEmbedSyntax(),
        HashtagMarkdownSyntax(),
      ],
      blockSyntaxes: [SpoilerMarkdownSyntax(), ConfigShareMarkdownSyntax()],
      builders: {
        'sub': SubscriptMarkdownBuilder(),
        'sup': SuperscriptMarkdownBuilder(),
        'mention': MentionMarkdownBuilder(originInstance: originInstance),
        'video': VideoMarkdownBuilder(enableBlur: nsfw),
        'spoiler': SpoilerMarkdownBuilder(originInstance: originInstance),
        'config-share': ConfigShareMarkdownBuilder(),
        if (context.read<AppController>().serverSoftware ==
              ServerSoftware.mbin)
            'tag': HashtagMarkdownBuilder(),
      },
    );
  }
}
