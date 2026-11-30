import 'package:auto_route/auto_route.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart' as mdf;
import 'package:interstellar/src/api/feed_source.dart';
import 'package:interstellar/src/controller/router.gr.dart';
import 'package:interstellar/src/screens/feed/feed_agregator.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';

class HashtagMarkdownSyntax extends md.InlineSyntax {
  new() : super(_tagPattern, startCharacter: '#'.codeUnitAt(0));

  /*
    This expression checks the following:

    - Ensure there is no more than one # at the start.
    - Ensure there is not a word character preceding the match.
    - Match only word characters after the #.
    - Don't match if there are only digits after the #.
    - Ensure the match ends at the end of the whole set of word characters.
    - Ensure there is not a # immediately following the match.
   */
  static const String _tagPattern = r'(?<!#)\B#(?!\d+\b)(\w+)\b(?!#)';

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final tag = match.group(0);

    final node = md.Element.text('tag', tag ?? 'unknown');

    parser.addNode(node);

    return true;
  }
}

class HashtagMarkdownBuilder extends mdf.MarkdownElementBuilder {
  new();

  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    return RichText(
      text: TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: HashtagWidget(element.textContent),
          ),
        ],
      ),
    );
  }
}

class HashtagWidget extends StatelessWidget {
  const new(this.tag, {super.key});

  final String tag;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: InkWell(
              child: Text(tag, style: const TextStyle(color: Colors.blue)),
              onTap: () => context.router.push(
                FeedRoute(
                  feedName: tag,
                  feed: FeedAggregator.fromSingleSource(
                    name: tag,
                    source: FeedSource.tag,
                    sourceId: tag,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
