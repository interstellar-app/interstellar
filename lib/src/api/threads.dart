import 'package:collection/collection.dart';
import 'package:image_picker/image_picker.dart';
import 'package:interstellar/src/api/client.dart';
import 'package:interstellar/src/api/feed_source.dart';
import 'package:interstellar/src/controller/server.dart';
import 'package:interstellar/src/models/event.dart';
import 'package:interstellar/src/models/feed_item.dart';
import 'package:interstellar/src/models/post.dart';
import 'package:interstellar/src/utils/models.dart';
import 'package:interstellar/src/utils/utils.dart';

const Map<FeedSort, String> lemmyFeedSortMap = {
  FeedSort.active: 'Active',
  FeedSort.hot: 'Hot',
  FeedSort.newest: 'New',
  FeedSort.oldest: 'Old',
  FeedSort.top: 'TopAll',
  FeedSort.commented: 'MostComments',
  FeedSort.topDay: 'TopDay',
  FeedSort.topWeek: 'TopWeek',
  FeedSort.topMonth: 'TopMonth',
  FeedSort.topYear: 'TopYear',
  FeedSort.newComments: 'NewComments',
  FeedSort.topHour: 'TopHour',
  FeedSort.topSixHour: 'TopSixHour',
  FeedSort.topTwelveHour: 'TopTwelveHour',
  FeedSort.topThreeMonths: 'TopThreeMonths',
  FeedSort.topSixMonths: 'TopSixMonths',
  FeedSort.topNineMonths: 'TopNineMonths',
  FeedSort.controversial: 'Controversial',
  FeedSort.scaled: 'Scaled',
};

class APIThreads {
  new(this.client);

  final ServerClient client;

  Future<FeedPage> listCombined(
    FeedSource source, {
    String? sourceId,
    String? page,
    FeedSort? sort,
    bool includeBoosts = false,
  }) async {
    if (client.software != ServerSoftware.mbin ||
        source == FeedSource.tag ||
        source == FeedSource.domain) {
      return FeedPage.fromPosts(
        await list(source, sourceId: sourceId, page: page, sort: sort),
      );
    }
    final path = switch (source) {
      FeedSource.all || FeedSource.local => '/combined/v2',
      FeedSource.subscribed => '/combined/v2/subscribed',
      FeedSource.moderated => '/combined/v2/moderated',
      FeedSource.favorited => '/combined/v2/favourited',
      FeedSource.community => '/magazine/${sourceId!}/combined/v2',
      // FeedSource.user => '/users/${sourceId!}/content',
      _ => throw Exception('Unsupported Combined feed source'),
    };

    // Mbin combined/v2 route uses two different cursor values. Interstellar
    // combines them into one string, separated by a newline.
    final [currCursor1, currCursor2] = (page ?? '\n').split('\n');

    final response = await client.get(
      path,
      queryParams: {
        'cursor': currCursor1,
        'cursor2': currCursor2,
        'sort': mbinGetSort(sort)?.name,
        'time': mbinGetSortTime(sort),
        if (source == FeedSource.local) 'federation': 'local',
        if (includeBoosts) 'includeBoosts': 'true',
      },
    );
    final json = response.bodyJson;

    final paginationJson = json['pagination']! as JsonMap;
    final nextCursor1 = paginationJson['nextCursor'] as String?;
    final nextCursor2 = paginationJson['nextCursor2'] as String?;

    final nextPage = nextCursor1 == null && nextCursor2 == null
        ? null
        : '$nextCursor1\n$nextCursor2';

    return FeedPage.fromMbinCombined(json, nextPage);
  }

  Future<PostListModel> list(
    FeedSource source, {
    String? sourceId,
    String? page,
    FeedSort? sort,
  }) async {
    switch (client.software) {
      case ServerSoftware.mbin:
        final path = switch (source) {
          FeedSource.all => '/entries',
          FeedSource.local => '/entries',
          FeedSource.subscribed => '/entries/subscribed',
          FeedSource.moderated => '/entries/moderated',
          FeedSource.favorited => '/entries/favourited',
          FeedSource.community => '/magazine/${sourceId!}/entries',
          FeedSource.user => '/users/${sourceId!}/entries',
          FeedSource.domain => '/domain/${sourceId!}/entries',
          FeedSource.feed => throw Exception(
            'Feeds source not allowed for mbin',
          ),
          FeedSource.topic => throw Exception(
            'Topics source not allowed for mbin',
          ),
          FeedSource.tag => '/tag/${sourceId!}/entries',
        };
        final query = {
          'p': page,
          if (source == FeedSource.tag) 'sortBy': mbinGetSort(sort)?.name,
          if (source != FeedSource.tag) 'sort': mbinGetSort(sort)?.name,
          'time': mbinGetSortTime(sort),
          if (source == FeedSource.local) 'federation': 'local',
        };

        final response = await client.get(path, queryParams: query);

        return PostListModel.fromMbinEntries(response.bodyJson);

      case ServerSoftware.lemmy:
        if (source == FeedSource.user) {
          const path = '/user';
          final query = {
            'person_id': sourceId.toString(),
            'page': page,
            'sort': lemmyFeedSortMap[sort],
          };

          final response = await client.get(path, queryParams: query);

          final json = response.bodyJson;

          json['next_page'] = lemmyCalcNextIntPage(
            json['posts']! as List<dynamic>,
            page,
          );

          return PostListModel.fromLemmy(
            json,
            langCodeIdPairs: await client.languageCodeIdPairs(),
          );
        }

        const path = '/post/list';
        final query = {'page_cursor': page, 'sort': lemmyFeedSortMap[sort]}
          ..addAll(switch (source) {
            FeedSource.all => {'type_': 'All'},
            FeedSource.local => {'type_': 'Local'},
            FeedSource.subscribed => {'type_': 'Subscribed'},
            FeedSource.moderated => {'type_': 'ModeratorView'},
            FeedSource.favorited => {'liked_only': 'true'},
            FeedSource.community => {'community_id': sourceId},
            FeedSource.user => throw UnreachableError(),
            FeedSource.domain => throw Exception(
              'Domain source not allowed for lemmy',
            ),
            FeedSource.feed => throw Exception(
              'Feeds source not allowed for lemmy',
            ),
            FeedSource.topic => throw Exception(
              'Topics source not allowed for lemmy',
            ),
            FeedSource.tag => throw Exception(
              'Tags source not allowed for lemmy',
            ),
          });

        final response = await client.get(path, queryParams: query);

        return PostListModel.fromLemmy(
          response.bodyJson,
          langCodeIdPairs: await client.languageCodeIdPairs(),
        );

      case ServerSoftware.piefed:
        const path = '/post/list';
        final query = {'page': page, 'sort': lemmyFeedSortMap[sort]}
          ..addAll(switch (source) {
            FeedSource.all => {'type_': 'All'},
            FeedSource.local => {'type_': 'Local'},
            FeedSource.subscribed => {'type_': 'Subscribed'},
            FeedSource.moderated => {'type_': 'ModeratorView'},
            FeedSource.favorited => {'liked_only': 'true'},
            FeedSource.community => {'community_id': sourceId},
            FeedSource.user => {'person_id': sourceId.toString()},
            FeedSource.domain => throw Exception(
              'Domain source not allowed for fromPiefed',
            ),
            FeedSource.feed => {'feed_id': sourceId.toString()},
            FeedSource.topic => {'topic_id': sourceId.toString()},
            FeedSource.tag => throw Exception(
              'Tags source not allowed for Piefed',
            ),
          });

        final response = await client.get(path, queryParams: query);

        return PostListModel.fromPiefed(
          response.bodyJson,
          langCodeIdPairs: await client.languageCodeIdPairs(),
        );
    }
  }

  Future<PostModel> get(int postId) async {
    switch (client.software) {
      case ServerSoftware.mbin:
        final path = '/entry/$postId';

        final response = await client.get(path);

        return PostModel.fromMbinEntry(response.bodyJson);

      case ServerSoftware.lemmy:
        const path = '/post';
        final query = {'id': postId.toString()};

        final response = await client.get(path, queryParams: query);

        return PostModel.fromLemmy(
          response.bodyJson,
          langCodeIdPairs: await client.languageCodeIdPairs(),
        );

      case ServerSoftware.piefed:
        const path = '/post';
        final query = {'id': postId.toString()};

        final response = await client.get(path, queryParams: query);

        return PostModel.fromPiefed(
          response.bodyJson,
          langCodeIdPairs: await client.languageCodeIdPairs(),
        );
    }
  }

  Future<PostModel> vote(
    int postId,
    int choice,
    int newScore, {
    String? emoji,
  }) async {
    switch (client.software) {
      case ServerSoftware.mbin:
        final path = choice == 1
            ? '/entry/$postId/favourite'
            : '/entry/$postId/vote/$choice';

        final response = await client.put(path);

        return PostModel.fromMbinEntry(response.bodyJson);

      case ServerSoftware.lemmy:
        final response = await client.post(
          '/post/like',
          body: {'post_id': postId, 'score': newScore},
        );

        return PostModel.fromLemmy(
          response.bodyJson,
          langCodeIdPairs: await client.languageCodeIdPairs(),
        );

      case ServerSoftware.piefed:
        final response = await client.post(
          '/post/like',
          body: {'post_id': postId, 'score': newScore, 'emoji': ?emoji},
        );

        return PostModel.fromPiefed(
          response.bodyJson,
          langCodeIdPairs: await client.languageCodeIdPairs(),
        );
    }
  }

  Future<PostModel> boost(int postId) async {
    switch (client.software) {
      case ServerSoftware.mbin:
        final path = '/entry/$postId/vote/1';

        final response = await client.put(path);

        return PostModel.fromMbinEntry(response.bodyJson);

      case ServerSoftware.lemmy:
        throw Exception('Tried to boost on lemmy');

      case ServerSoftware.piefed:
        throw Exception('Tried to boost on piefed');
    }
  }

  Future<PostModel> votePoll(int postId, List<int> choiceIds) async {
    switch (client.software) {
      case ServerSoftware.mbin:
        throw Exception('Tried to vote on a poll on mbin');
      case ServerSoftware.lemmy:
        throw Exception('Tried to vote on a poll on lemmy');
      case ServerSoftware.piefed:
        const path = '/post/poll_vote';
        final response = await client.post(
          path,
          body: {'post_id': postId, 'choice_id': choiceIds},
        );
        return PostModel.fromPiefed(
          response.bodyJson,
          langCodeIdPairs: await client.languageCodeIdPairs(),
        );
    }
  }

  Future<PostModel> edit(
    int postId,
    String title,
    bool? isOc,
    String body,
    String? lang,
    bool? isAdult,
  ) async {
    switch (client.software) {
      case ServerSoftware.mbin:
        final path = '/entry/$postId';

        final response = await client.put(
          path,
          body: {
            'title': title,
            'tags': [],
            'isOc': isOc,
            'body': body,
            'lang': lang,
            'isAdult': isAdult,
          },
        );

        return PostModel.fromMbinEntry(response.bodyJson);

      case ServerSoftware.lemmy:
        const path = '/post';

        final response = await client.put(
          path,
          body: {
            'post_id': postId,
            'name': title,
            'body': body,
            'nsfw': isAdult,
          },
        );

        return PostModel.fromLemmy(
          response.bodyJson,
          langCodeIdPairs: await client.languageCodeIdPairs(),
        );

      case ServerSoftware.piefed:
        const path = '/post';

        final response = await client.put(
          path,
          body: {
            'post_id': postId,
            'name': title,
            'body': body,
            'nsfw': isAdult,
          },
        );

        return PostModel.fromPiefed(
          response.bodyJson,
          langCodeIdPairs: await client.languageCodeIdPairs(),
        );
    }
  }

  Future<void> delete(int postID) async {
    switch (client.software) {
      case ServerSoftware.mbin:
        final response = await client.delete('/entry/$postID');

        return;

      case ServerSoftware.lemmy:
        final response = await client.post(
          '/post/delete',
          body: {'post_id': postID, 'deleted': true},
        );

        return;

      case ServerSoftware.piefed:
        final response = await client.post(
          '/post/delete',
          body: {'post_id': postID, 'deleted': true},
        );

        return;
    }
  }

  Future<PostModel> assignFlairs(int postId, List<int> flairIds) async {
    switch (client.software) {
      case ServerSoftware.mbin:
        throw UnsupportedError(
          'Mbin doesnt support assigning flairs to a post',
        );
      case ServerSoftware.lemmy:
        throw UnsupportedError(
          'Lemmy doesnt support assigning flairs to a post',
        );
      case ServerSoftware.piefed:
        const path = '/post/assign_flair';
        final response = await client.post(
          path,
          body: {'post_id': postId, 'flair_id_list': flairIds},
        );

        return PostModel.fromPiefed({
          'post_view': response.bodyJson,
        }, langCodeIdPairs: await client.languageCodeIdPairs());
    }
  }

  Future<PostModel> create({
    required int communityId,
    required String title,
    required String lang,
    String? body,
    String? url,
    XFile? image,
    String? alt,
    bool isAdult = false,
    bool isOc = false,
    List<String> tags = const [],
  }) async {
    switch (client.software) {
      case ServerSoftware.mbin:
        assert(
          body?.isNotEmpty != null || url?.isNotEmpty != null || image != null,
          'Post needs either a body an url or an image.',
        );
        tags = tags.where((tag) => tag.isNotEmpty).toList();

        final path = '/magazine/$communityId/entries';

        final response = await client.postMultipart(
          path,
          fields: {
            'title': title,
            'url': ?url,
            for (var i = 0; i < tags.length; ++i) 'tags[$i]': tags[i],
            'isOc': isOc.toString(),
            if (body != null && body.isNotEmpty) 'body': body,
            'lang': lang,
            'isAdult': isAdult.toString(),
            'alt': ?alt,
          },
          files: {'uploadImage': ?image},
        );

        return PostModel.fromMbinEntry(response.bodyJson);

      case ServerSoftware.lemmy:
        if (image != null) {
          const uploadPath = '/pictrs/image';

          final pictrsResponse = await client.postMultipart(
            uploadPath,
            files: {'images[]': image},
          );

          final imageName =
              ((pictrsResponse.bodyJson['files']! as List<Object?>).first!
                      as JsonMap)['file']
                  as String?;

          url = 'https://${client.domain}/pictrs/image/$imageName';
        }

        const path = '/post';
        final response = await client.post(
          path,
          body: {
            'name': title,
            'community_id': communityId,
            'url': url,
            'body': body,
            'nsfw': isAdult,
            'alt_text': alt,
            'language_id': await client.languageIdFromCode(lang),
          },
        );

        return PostModel.fromLemmy(
          response.bodyJson,
          langCodeIdPairs: await client.languageCodeIdPairs(),
        );

      case ServerSoftware.piefed:
        if (image != null) {
          const uploadPath = '/upload/image';

          final uploadResponse = await client.postMultipart(
            uploadPath,
            files: {'file': image},
          );

          final imageUrl = uploadResponse.bodyJson['url'] as String?;

          url = imageUrl;
        }

        const path = '/post';
        final response = await client.post(
          path,
          body: {
            'title': title,
            'community_id': communityId,
            'url': ?url,
            'body': ?body,
            'nsfw': isAdult,
            'alt_text': ?alt,
            'language_id': await client.languageIdFromCode(lang),
          },
        );

        return PostModel.fromPiefed(
          response.bodyJson,
          langCodeIdPairs: await client.languageCodeIdPairs(),
        );
    }
  }

  Future<PostModel> createPoll(
    int communityId, {
    required String title,
    required bool isOc,
    required String body,
    required String lang,
    required bool isAdult,
    required List<String> choices,
    required DateTime? endDate,
    required String mode,
  }) async {
    switch (client.software) {
      case ServerSoftware.mbin:
        throw UnimplementedError('Polls are unsupported on mbin');

      case ServerSoftware.lemmy:
        throw UnimplementedError('Polls are unsupported on lemmy');

      case ServerSoftware.piefed:
        const path = '/post';
        final response = await client.post(
          path,
          body: {
            'title': title,
            'community_id': communityId,
            'body': body,
            'nsfw': isAdult,
            'language_id': await client.languageIdFromCode(lang),
            'poll': {
              if (endDate != null)
                'end_poll': endDate.toUtc().toIso8601String(),
              'mode': mode,
              'choices': choices
                  .mapIndexed(
                    (index, choice) => {
                      'id': index,
                      'choice_text': choice,
                      'sort_order': index,
                    },
                  )
                  .toList(),
            },
          },
        );

        return PostModel.fromPiefed(
          response.bodyJson,
          langCodeIdPairs: await client.languageCodeIdPairs(),
        );
    }
  }

  Future<PostModel> createEvent(
    int communityId, {
    required String title,
    required bool isOc,
    required String body,
    required String lang,
    required bool isAdult,
    required DateTime startDate,
    required DateTime endDate,
    required String timezone,
    String? onlineUrl,
    JoinMode joinMode = JoinMode.free,
    bool online = true,
    String feeCurrency = 'USD',
    int fee = 0,
  }) async {
    switch (client.software) {
      case ServerSoftware.mbin:
        throw UnimplementedError('Events are unsupported on mbin');

      case ServerSoftware.lemmy:
        throw UnimplementedError('Events are unsupported on lemmy');

      case ServerSoftware.piefed:
        const path = '/post';
        final response = await client.post(
          path,
          body: {
            'title': title,
            'community_id': communityId,
            'body': body,
            'nsfw': isAdult,
            'language_id': await client.languageIdFromCode(lang),
            'event': {
              'start': startDate.toUtc().toIso8601String(),
              'end': endDate.toUtc().toIso8601String(),
              'timezone': timezone,
              'online_link': ?onlineUrl,
              'join_mode': joinMode.name,
              'online': online,
              'event_fee_currency': feeCurrency,
              'event_fee_amount': fee,
            },
          },
        );

        return PostModel.fromPiefed(
          response.bodyJson,
          langCodeIdPairs: await client.languageCodeIdPairs(),
        );
    }
  }

  Future<void> report(int postId, String reason) async {
    switch (client.software) {
      case ServerSoftware.mbin:
        final path = '/entry/$postId/report';

        final response = await client.post(path, body: {'reason': reason});

      case ServerSoftware.lemmy:
        const path = '/post/report';

        final response = await client.post(
          path,
          body: {'post_id': postId, 'reason': reason},
        );

      case ServerSoftware.piefed:
        const path = '/post/report';

        final response = await client.post(
          path,
          body: {'post_id': postId, 'reason': reason},
        );
    }
  }

  Future<void> markAsRead(List<int> postIds, bool read) async {
    switch (client.software) {
      case ServerSoftware.mbin:
        throw UnsupportedError('Mbin doesnt support marking posts as read');
      case ServerSoftware.lemmy:
        const path = '/post/mark_as_read';

        final response = await client.post(
          path,
          body: {'post_ids': postIds, 'read': read},
        );
      case ServerSoftware.piefed:
        const path = '/post/mark_as_read';

        final response = await client.post(
          path,
          body: {'post_ids': postIds, 'read': read},
        );
    }
  }
}
