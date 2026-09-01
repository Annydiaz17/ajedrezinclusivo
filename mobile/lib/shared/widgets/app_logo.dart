import 'package:flutter/material.dart';

import '../../core/branding/app_brand.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 128});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Logotipo de ${AppBrand.name}',
      child: Image.asset(
        AppBrand.logoAsset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    );
  }
}
