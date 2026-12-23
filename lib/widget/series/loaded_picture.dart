import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// A picture that arrives later; [placeholder] until then and without one. Fetched once per [owner], also
/// when the row is built again while scrolling.
class LoadedPicture extends StatelessWidget {
  const LoadedPicture({super.key, required this.owner, required this.load, required this.placeholder});

  final Object owner;
  final Future<Uint8List?> Function() load;
  final Widget placeholder;

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _pictures[owner] ??= load().catchError((_) => null),
    builder: (context, snapshot) {
      final bytes = snapshot.data;
      if (bytes == null || bytes.isEmpty) return placeholder;
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => placeholder,
      );
    },
  );

  static final _pictures = Expando<Future<Uint8List?>>();
}
