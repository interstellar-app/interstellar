import 'package:interstellar/src/controller/server.dart';
import 'package:material_ui/material_ui.dart';

class ServerSoftwareIndicator extends StatelessWidget {
  const new({required this.label, required this.software, super.key});

  final String label;
  final ServerSoftware software;

  @override
  Widget build(BuildContext context) {
    return Badge(
      label: Text(software.title),
      backgroundColor: software.color,
      textColor: Colors.white,
      alignment: Alignment.centerRight,
      offset: const Offset(20, -6),
      child: Text(label),
    );
  }
}
