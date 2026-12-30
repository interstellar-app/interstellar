import 'package:interstellar/src/models/image.dart';
import 'package:interstellar/src/utils/utils.dart';

DateTime? optionalDateTime(String? value) =>
    value == null ? null : DateTime.parse(value);

List<String>? optionalStringList(Object? json) =>
    json == null ? null : (json as List<dynamic>).cast<String>();

Map<String, String?> mbinParsePage(String? page) {
  if (page?.contains('\n') ?? false) {
    // Mbin combined/v2 route uses two different cursor values. Interstellar
    // combines them into one string, separated by a newline.
    final [currCursor1, currCursor2] = page!.split('\n');
    return {'cursor': currCursor1, 'cursor2': currCursor2};
  }
  return {'p': page};
}

String? mbinCalcNextPaginationPage(JsonMap pagination) {
  final nextCursor1 = pagination['nextCursor'] as String?;
  final nextCursor2 = pagination['nextCursor2'] as String?;
  final nextPage = nextCursor1 == null && nextCursor2 == null
      ? null
      : '$nextCursor1\n$nextCursor2';
  if (nextPage != null) return nextPage;

  final currentPage = pagination['currentPage'] as int?;
  final maxPage = pagination['maxPage'] as int?;
  if (currentPage == null || maxPage == null) return null;
  return (currentPage < maxPage) ? (currentPage + 1).toString() : null;
}

ImageModel? mbinGetOptionalImage(JsonMap? json) {
  return json == null || (json['storageUrl'] ?? json['sourceUrl']) == null
      ? null
      : ImageModel.fromMbin(json);
}

ImageModel? lemmyGetOptionalImage(
  String? src, [
  String? altText,
  JsonMap? details,
]) {
  return src == null ? null : ImageModel.fromLemmy(src, altText, details);
}

String mbinNormalizeUsername(String username) {
  return username.startsWith('@') ? username.substring(1) : username;
}

/// Converts lemmy and piefed's local name to Mbin's standard name
String getLemmyPiefedActorName(JsonMap json) {
  final name = (json['user_name'] ?? json['name'])! as String;

  return (json['local']! as bool)
      ? name
      : '$name@${Uri.parse(json['actor_id']! as String).host}';
}

String? lemmyCalcNextIntPage(List<dynamic> list, String? currentPage) =>
    list.isEmpty ? null : (int.parse(currentPage ?? '1') + 1).toString();
