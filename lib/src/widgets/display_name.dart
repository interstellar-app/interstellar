import 'package:interstellar/src/controller/controller.dart';
import 'package:interstellar/src/models/image.dart';
import 'package:interstellar/src/widgets/avatar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class DisplayName extends StatelessWidget {
  const new(
    this.name, {
    super.key,
    this.displayName,
    this.modifier,
    this.icon,
    this.onTap,
    this.onLongPress,
  });

  final String name;
  final String? displayName;
  final String? modifier;
  final ImageModel? icon;
  final void Function()? onTap;
  final void Function()? onLongPress;

  @override
  Widget build(BuildContext context) {
    final nameTuple = name.split('@');
    final localName = '${modifier ?? ''}${displayName ?? nameTuple.first}';
    final hostName = nameTuple.length > 1 ? nameTuple[1] : null;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      onSecondaryTap: onLongPress,
      borderRadius: BorderRadius.circular(15),
      child: Row(
        mainAxisSize: .min,
        spacing: 4,
        children: [
          if (icon != null) Avatar(icon, radius: 14),
          if (icon == null) const SizedBox(width: 2),
          Text(
            localName +
                (context.watch<AppController>().profile.alwaysShowInstance
                    ? '@${hostName ?? context.watch<AppController>().instanceHost}'
                    : ''),
            style: Theme.of(context).textTheme.labelLarge,
            softWrap: false,
            overflow: TextOverflow.fade,
          ),
          if (!context.watch<AppController>().profile.alwaysShowInstance &&
              hostName != null)
            Tooltip(
              message: hostName,
              triggerMode: TooltipTriggerMode.tap,
              child: const Padding(
                padding: EdgeInsets.fromLTRB(2, 3, 3, 3),
                child: Text('@'),
              ),
            ),
          if (!(!context.watch<AppController>().profile.alwaysShowInstance &&
              hostName != null))
            const SizedBox(width: 2),
        ],
      ),
    );
  }
}
