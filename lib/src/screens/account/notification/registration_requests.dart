import 'package:auto_route/auto_route.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:interstellar/src/controller/controller.dart';
import 'package:interstellar/src/models/admin.dart';
import 'package:interstellar/src/utils/utils.dart';
import 'package:interstellar/src/widgets/loading_button.dart';
import 'package:interstellar/src/widgets/markdown/markdown.dart';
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
        itemBuilder: (context, item, index) => Padding(
          padding: const EdgeInsets.all(12),
          child: Card.outlined(
            clipBehavior: Clip.antiAlias,
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.only(
                top: 4,
                right: 4,
                bottom: 8,
                left: 8,
              ),
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: .stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(item.user.name),
                            ),
                            if (item.email != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(item.email!),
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
                  if (item.application != null && item.application!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Markdown(
                        item.application!,
                        context.watch<AppController>().instanceHost,
                      ),
                    ),
                ],
              ),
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
