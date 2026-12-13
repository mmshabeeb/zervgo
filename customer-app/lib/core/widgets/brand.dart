import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// ZervGo full logo, picking the variant that suits the current theme.
class ZLogo extends StatelessWidget {
  const ZLogo({super.key, this.width = 160, this.forceDark});
  final double width;
  final bool? forceDark;
  @override
  Widget build(BuildContext context) {
    final dark = forceDark ?? context.z.isDark;
    return Image.asset(
      dark ? 'assets/images/logo-dark.png' : 'assets/images/logo-light.png',
      width: width,
      semanticLabel: 'ZervGo',
      filterQuality: FilterQuality.high,
    );
  }
}

class ZLogoMark extends StatelessWidget {
  const ZLogoMark({super.key, this.width = 36, this.forceDark});
  final double width;
  final bool? forceDark;
  @override
  Widget build(BuildContext context) {
    final dark = forceDark ?? context.z.isDark;
    return Image.asset(
      dark ? 'assets/images/logo-mark-dark.png' : 'assets/images/logo-mark-light.png',
      width: width,
      semanticLabel: 'ZervGo',
      filterQuality: FilterQuality.high,
    );
  }
}
