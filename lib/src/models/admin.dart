import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:interstellar/src/models/user.dart';
import 'package:interstellar/src/utils/models.dart';
import 'package:interstellar/src/utils/utils.dart';

part 'admin.freezed.dart';

@freezed
abstract class UserRegistrationListModel with _$UserRegistrationListModel {
  const factory({
    required List<UserRegistrationModel> items,
    required String? nextPage,
  }) = _UserRegistrationListModel;

  factory fromMbin(JsonMap json) => UserRegistrationListModel(
    items: (json['items']! as List<dynamic>)
        .map((post) => UserRegistrationModel.fromMbin(post as JsonMap))
        .toList(),
    nextPage: mbinCalcNextPaginationPage(json['pagination']! as JsonMap),
  );

  factory fromLemmy(JsonMap json) => UserRegistrationListModel(
    items: (json['registration_applications']! as List<dynamic>)
        .map((item) => UserRegistrationModel.fromLemmy(item as JsonMap))
        .toList(),
    nextPage: json['next_page'] as String?,
  );

  factory fromPiefed(JsonMap json) => UserRegistrationListModel(
    items: (json['registrations']! as List<dynamic>)
        .map((item) => UserRegistrationModel.fromPiefed(item as JsonMap))
        .toList(),
    nextPage: json['next_page'] as String?,
  );
}

@freezed
abstract class UserRegistrationModel with _$UserRegistrationModel {
  const factory({
    required int id,
    required UserModel user,
    required String? application,
    required String? email,
  }) = _UserRegistrationModel;

  factory fromMbin(JsonMap json) => UserRegistrationModel(
    id: json['userId']! as int,
    user: UserModel.fromMbin(json),
    application: json['applicationText'] as String?,
    email: json['email'] as String?,
  );

  factory fromLemmy(JsonMap json) {
    final registrationApplicationJson =
        json['registration_application']! as JsonMap;

    return UserRegistrationModel(
      id: registrationApplicationJson['id']! as int,
      user: UserModel.fromLemmy(json['creator']! as JsonMap),
      application: registrationApplicationJson['answer'] as String?,
      email: (json['creator_local_user']! as JsonMap)['email'] as String?,
    );
  }

  factory fromPiefed(JsonMap json) => UserRegistrationModel(
    id: json['user_id']! as int,
    user: UserModel(
      id: json['id']! as int,
      name: json['user_name']! as String,
      avatar: null,
      createdAt: DateTime.parse(json['applied_at']! as String),
      isBot: false,
      apId: null,
    ),
    application: json['answer'] as String?,
    email: json['email'] as String?,
  );
}
