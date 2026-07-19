import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';

import '../../../CommonWidgets/core/language/translate_widget.dart';
import '../../../CommonWidgets/globals.dart';
import 'package:provider/provider.dart';
import '../../../CommonWidgets/core/providers/language_provider.dart';
import '../services/supervisor_scanner_service.dart';

class SupervisorBarcodeScannerPage extends StatefulWidget {
  const SupervisorBarcodeScannerPage({super.key});

  @override
  State<SupervisorBarcodeScannerPage> createState() =>
      _SupervisorBarcodeScannerPageState();
}

class _SupervisorBarcodeScannerPageState
    extends State<SupervisorBarcodeScannerPage> {
  late final MobileScannerController _controller;
  String? _lastScannedCode;
  bool _hasScanResult = false;
  bool _isProcessing = false;
  ScanResult? _scanResult;
  final SupervisorScannerService _scannerService = SupervisorScannerService();

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      formats: const [
        BarcodeFormat.qrCode,
        BarcodeFormat.code128,
        BarcodeFormat.code39,
        BarcodeFormat.ean13,
        BarcodeFormat.ean8,
      ],
    );
  }

  @override
  Future<void> dispose() async {
    await _controller.dispose();
    super.dispose();
  }

  Future<void> _handleDetection(BarcodeCapture capture) async {
    if (_isProcessing) return;

    final barcode = capture.barcodes.firstOrNull;
    final value = barcode?.rawValue;

    if (value == null || value.isEmpty || value == _lastScannedCode) {
      return;
    }

    setState(() {
      _lastScannedCode = value;
      _hasScanResult = true;
      _isProcessing = true;
      _scanResult = null;
    });

    try {
      final result = await _scannerService.processBarcodeScan(value);
      if (mounted) {
        setState(() {
          _scanResult = result;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _scanResult = ScanResult(success: false, message: 'Failed to scan');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  void _clearResult() {
    setState(() {
      _lastScannedCode = null;
      _hasScanResult = false;
      _isProcessing = false;
      _scanResult = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: isDark ? Colors.grey[900] : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            HugeIcons.strokeRoundedArrowLeft01,
            color: isDark ? Colors.white : Colors.black,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: tr(
          'Scan Worker Code',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Switch camera',
            icon: Icon(
              HugeIcons.strokeRoundedCameraRotated01,
              color: isDark ? Colors.white : Colors.black,
            ),
            onPressed: () => _controller.switchCamera(),
          ),
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              final torchEnabled = state.torchState == TorchState.on;
              return IconButton(
                tooltip: torchEnabled ? 'Turn flash off' : 'Turn flash on',
                icon: Icon(
                  torchEnabled
                      ? HugeIcons.strokeRoundedFlash
                      : HugeIcons.strokeRoundedFlashOff,
                  color: isDark ? Colors.white : Colors.black,
                ),
                onPressed: state.torchState == TorchState.unavailable
                    ? null
                    : () => _controller.toggleTorch(),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final scanSize = constraints.maxWidth < 420
                    ? constraints.maxWidth * 0.72
                    : 320.0;
                final scanWindow = Rect.fromCenter(
                  center: Offset(
                    constraints.maxWidth / 2,
                    constraints.maxHeight / 2 - 48,
                  ),
                  width: scanSize,
                  height: scanSize,
                );

                return MobileScanner(
                  controller: _controller,
                  scanWindow: scanWindow,
                  fit: BoxFit.cover,
                  tapToFocus: true,
                  onDetect: _handleDetection,
                  errorBuilder: (context, error) => _ScannerErrorView(
                    message:
                        error.errorDetails?.message ?? 'Camera is unavailable',
                  ),
                  overlayBuilder: (context, constraints) => CustomPaint(
                    painter: _ScannerOverlayPainter(
                      scanWindow: scanWindow,
                      borderColor: AppStyle.primaryColor,
                    ),
                    child: const SizedBox.expand(),
                  ),
                );
              },
            ),
            Positioned(
              left: 24,
              right: 24,
              top: 28,
              child: Column(
                children: [
                  tr(
                    'Worker attendance scan',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  tr(
                    'Ask the worker to show the code on their phone.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.orange.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          HugeIcons.strokeRoundedAlertCircle,
                          color: Colors.orange,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: tr(
                            'Scan only once. Scanning twice will toggle check-in/out.',
                            style: const TextStyle(
                              color: Colors.orange,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: _ScanResultPanel(
                code: _lastScannedCode,
                hasResult: _hasScanResult,
                isProcessing: _isProcessing,
                scanResult: _scanResult,
                onClearResult: _clearResult,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanResultPanel extends StatelessWidget {
  const _ScanResultPanel({
    required this.code,
    required this.hasResult,
    required this.isProcessing,
    required this.scanResult,
    required this.onClearResult,
  });

  final String? code;
  final bool hasResult;
  final bool isProcessing;
  final ScanResult? scanResult;
  final VoidCallback onClearResult;

  String catchTranslate(BuildContext context, String key) {
    final service = Provider.of<LanguageProvider>(context, listen: true);
    service.translate(key);
    return service.getCached(key) ?? key;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF202124) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: isProcessing
          ? Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  child: LoadingAnimationWidget.threeArchedCircle(
                    color: AppStyle.primaryColor,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: tr(
                    'Processing code...',
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.black54,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            )
          : hasResult && scanResult != null
          ? Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: (scanResult!.success ? Colors.green : Colors.red)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    scanResult!.success
                        ? HugeIcons.strokeRoundedCheckmarkCircle02
                        : HugeIcons.strokeRoundedAlertCircle,
                    color: scanResult!.success ? Colors.green : Colors.red,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        scanResult!.success
                            ? (scanResult!.employeeName ??
                                  catchTranslate(context, 'Employee'))
                            : catchTranslate(context, 'Failed to scan'),
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        catchTranslate(context, scanResult!.message),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: catchTranslate(context, 'Scan Next'),
                  onPressed: onClearResult,
                  icon: const Icon(HugeIcons.strokeRoundedRefresh),
                  color: AppStyle.primaryColor,
                ),
              ],
            )
          : Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppStyle.primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    HugeIcons.strokeRoundedQrCode,
                    color: AppStyle.primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: tr(
                    'Ready to scan worker code.',
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.black54,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ScannerErrorView extends StatelessWidget {
  const _ScannerErrorView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              HugeIcons.strokeRoundedCameraOff01,
              color: Colors.white,
              size: 56,
            ),
            const SizedBox(height: 16),
            tr(
              'Camera cannot be opened',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  const _ScannerOverlayPainter({
    required this.scanWindow,
    required this.borderColor,
  });

  final Rect scanWindow;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPath = Path()..addRect(Offset.zero & size);
    final cutoutPath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(scanWindow, const Radius.circular(18)),
      );
    final overlayPath = Path.combine(
      PathOperation.difference,
      backgroundPath,
      cutoutPath,
    );

    canvas.drawPath(
      overlayPath,
      Paint()..color = Colors.black.withValues(alpha: 0.52),
    );

    final borderPaint = Paint()
      ..color = borderColor
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const cornerLength = 36.0;
    final radius = RRect.fromRectAndRadius(
      scanWindow,
      const Radius.circular(18),
    );

    canvas.drawRRect(
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final left = scanWindow.left;
    final right = scanWindow.right;
    final top = scanWindow.top;
    final bottom = scanWindow.bottom;

    canvas.drawLine(
      Offset(left, top + 18),
      Offset(left, top + cornerLength),
      borderPaint,
    );
    canvas.drawLine(
      Offset(left + 18, top),
      Offset(left + cornerLength, top),
      borderPaint,
    );
    canvas.drawLine(
      Offset(right, top + 18),
      Offset(right, top + cornerLength),
      borderPaint,
    );
    canvas.drawLine(
      Offset(right - 18, top),
      Offset(right - cornerLength, top),
      borderPaint,
    );
    canvas.drawLine(
      Offset(left, bottom - 18),
      Offset(left, bottom - cornerLength),
      borderPaint,
    );
    canvas.drawLine(
      Offset(left + 18, bottom),
      Offset(left + cornerLength, bottom),
      borderPaint,
    );
    canvas.drawLine(
      Offset(right, bottom - 18),
      Offset(right, bottom - cornerLength),
      borderPaint,
    );
    canvas.drawLine(
      Offset(right - 18, bottom),
      Offset(right - cornerLength, bottom),
      borderPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerOverlayPainter oldDelegate) {
    return oldDelegate.scanWindow != scanWindow ||
        oldDelegate.borderColor != borderColor;
  }
}
