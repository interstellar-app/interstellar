import 'package:auto_route/auto_route.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:interstellar/src/controller/controller.dart';
import 'package:interstellar/src/models/admin.dart';
import 'package:interstellar/src/utils/utils.dart';
import 'package:interstellar/src/widgets/display_name.dart';
import 'package:interstellar/src/widgets/loading_button.dart';
import 'package:interstellar/src/widgets/paging.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

@RoutePage()
class RegistrationRequestsScreen extends StatefulWidget {
  const new({super.key});

  @override
  State<RegistrationRequestsScreen> createState() =>
      _RegistrationRequestsScreenState();
}

class _RegistrationRequestsScreenState
    extends State<RegistrationRequestsScreen> {
  late final _pagingController =
      AdvancedPagingController<String, UserRegistrationModel, int>(
        logger: context.read<AppController>().logger,
        firstPageKey: '',
        getItemId: (item) => item.id,
        fetchPage: (pageKey) async {
          final ac = context.read<AppController>();

          final newPage = await ac.api.admin.listRegistrationRequests(
            page: nullIfEmpty(pageKey),
          );

          return (newPage.items, newPage.nextPage);
        },
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(l(context).registrationRequests)),
      body: AdvancedPagedScrollView(
        controller: _pagingController,
        itemBuilder: (context, item, index) => Card.outlined(
          clipBehavior: Clip.antiAlias,
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.only(
              top: 4,
              right: 4,
              bottom: 8,
              left: 8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: DisplayName(item.user.name),
                        ),
                      ),
                    ],
                  ),
                ),
                LoadingIconButton(
                  onPressed: () async {
                    await context
                        .read<AppController>()
                        .api
                        .admin
                        .markRegistrationRequest(item.id, true);

                    _pagingController.value = _pagingController.value
                        .filterItems((subItem) => subItem.id != item.id);
                  },
                  icon: const Icon(Symbols.check_rounded),
                  tooltip: l(context).approveRegistration,
                ),
                LoadingIconButton(
                  onPressed: () async {
                    await context
                        .read<AppController>()
                        .api
                        .admin
                        .markRegistrationRequest(item.id, false);

                    _pagingController.value = _pagingController.value
                        .filterItems((subItem) => subItem.id != item.id);
                  },
                  icon: const Icon(Symbols.close_rounded),
                  tooltip: l(context).denyRegistration,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _pagingController.dispose();
    super.dispose();
  }
}
