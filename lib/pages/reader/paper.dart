import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../theme/brand.dart';

enum Paper {
  cream(Brand.background, Brand.font),
  white(Color(0xFFFFFFFF), Color(0xFF1B1B22)),
  dark(Color(0xFF15162E), Color(0xFFD9D8C6));

  const Paper(this.ground, this.ink);
  final Color ground;
  final Color ink;
}
