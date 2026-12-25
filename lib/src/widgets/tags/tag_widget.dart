import 'package:interstellar/src/controller/database/database.dart';
import 'package:material_ui/material_ui.dart';

class TagWidget extends StatelessWidget {
  const new({required this.tag, super.key});

  final Tag tag;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          margin: const EdgeInsets.only(right: 5),
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: tag.backgroundColor,
          ),
          child: Text(
            textAlign: TextAlign.center,
            tag.tag,
            style: TextStyle(color: tag.textColor),
          ),
        ),
      ],
    );
  }
}
