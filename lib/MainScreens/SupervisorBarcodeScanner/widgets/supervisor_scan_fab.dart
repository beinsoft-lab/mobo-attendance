import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../CommonWidgets/core/language/translate_widget.dart';
import '../../../CommonWidgets/core/providers/motion_provider.dart';
import '../../../CommonWidgets/globals.dart';
import '../pages/supervisor_barcode_scanner_page.dart';

class SupervisorScanFab extends StatelessWidget {
  const SupervisorScanFab({super.key, required this.motionProvider});

  final MotionProvider motionProvider;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      heroTag: 'supervisor_scan_fab',
      backgroundColor: AppStyle.primaryColor,
      foregroundColor: Colors.white,
      elevation: 8,
      icon: const Icon(HugeIcons.strokeRoundedQrCode),
      label: tr(
        'Scan',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: () {
        Navigator.push(
          context,
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const SupervisorBarcodeScannerPage(),
            transitionDuration: motionProvider.reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 300),
            reverseTransitionDuration: motionProvider.reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 300),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  if (motionProvider.reduceMotion) return child;
                  return FadeTransition(opacity: animation, child: child);
                },
          ),
        );
      },
    );
  }
}
