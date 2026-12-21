import 'package:interstellar/src/api/client.dart';
import 'package:interstellar/src/controller/server.dart';
import 'package:interstellar/src/models/admin.dart';
import 'package:interstellar/src/utils/models.dart';

class APIAdmin {
  new(this.client);

  final ServerClient client;

  Future<UserRegistrationListModel> listRegistrationRequests({
    String? page,
  }) async {
    switch (client.software) {
      case ServerSoftware.mbin:
        const path = '/admin/users/applications';

        final query = {'p': page};

        final response = await client.get(path, queryParams: query);

        return UserRegistrationListModel.fromMbin(response.bodyJson);

      case ServerSoftware.lemmy:
        const path = '/admin/registration_application/list';

        final query = {'page': page};

        final response = await client.get(path, queryParams: query);

        final json = response.bodyJson;

        json['next_page'] = lemmyCalcNextIntPage(
          json['registration_applications']! as List<dynamic>,
          page,
        );

        return UserRegistrationListModel.fromLemmy(json);

      case ServerSoftware.piefed:
        const path = '/admin/registration_application/list';

        final query = {'page': page};

        final response = await client.get(path, queryParams: query);

        final json = response.bodyJson;

        json['next_page'] = lemmyCalcNextIntPage(
          json['registrations']! as List<dynamic>,
          page,
        );

        return UserRegistrationListModel.fromPiefed(json);
    }
  }

  Future<void> markRegistrationRequest(int id, bool approve) async {
    switch (client.software) {
      case ServerSoftware.mbin:
        final path =
            '/api/admin/users/applications/$id/${approve ? 'approve' : 'reject'}';

        final response = await client.post(path);

        return;

      case ServerSoftware.lemmy:
        const path = '/admin/registration_application/approve';

        final body = {'id': id, 'approve': approve};

        final response = await client.put(path, body: body);

        return;

      case ServerSoftware.piefed:
        const path = '/admin/registration_application/approve';

        final body = {'user_id': id, 'approve': approve};

        final response = await client.put(path, body: body);

        return;
    }
  }
}
