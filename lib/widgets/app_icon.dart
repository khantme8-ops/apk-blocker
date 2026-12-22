import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../icon_map.dart';
import '../native.dart';
import '../theme.dart';

/// Shows the real brand SVG icon (official colour) when we have one for the
/// package, otherwise falls back to the app's own launcher icon.
class AppIcon extends StatelessWidget {
  final InstalledApp app;
  final double size;

  const AppIcon({super.key, required this.app, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final slug = kPackageIconMap[app.package];
    Widget child;
    if (slug != null) {
      child = SvgPicture.asset(
        'assets/icons/$slug.svg',
        width: size * 0.62,
        height: size * 0.62,
        fit: BoxFit.contain,
      );
    } else if (app.iconBase64 != null && app.iconBase64!.isNotEmpty) {
      try {
        final bytes = base64Decode(app.iconBase64!);
        child = Image.memory(
          Uint8List.fromList(bytes),
          width: size * 0.66,
          height: size * 0.66,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => _fallback(),
        );
      } catch (_) {
        child = _fallback();
      }
    } else {
      child = _fallback();
    }

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primarySofter,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  Widget _fallback() {
    return Icon(
      Icons.apps_rounded,
      size: size * 0.5,
      color: AppColors.primary,
    );
  }
}
