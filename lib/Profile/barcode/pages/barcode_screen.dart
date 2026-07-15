import 'dart:developer' as dev;
import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:screen_brightness/screen_brightness.dart';
import '../../../CommonWidgets/core/language/translate_widget.dart';
import '../../../CommonWidgets/core/providers/license_provider.dart';
import '../bloc/barcode_bloc.dart';
import '../bloc/barcode_event.dart';
import '../bloc/barcode_state.dart';

class BarcodeScreen extends StatefulWidget {
  const BarcodeScreen({super.key});

  @override
  State<BarcodeScreen> createState() => _BarcodeScreenState();
}

class _BarcodeScreenState extends State<BarcodeScreen> {
  final DateTime trialsEnd = DateTime(2026, 11, 31);
  final DateTime dateNow = DateTime.now();

  @override
  void initState() {
    super.initState();
    dev.log(
      'BarcodeScreen initialized: dispatching LoadBarcodeEvent and verifying license',
      name: 'BarcodeScreen',
    );

    // Refresh license status from server
    context.read<LicenseProvider>().verifyLicense();

    // Dispatch LoadBarcodeEvent to ensure barcode is loaded/refreshed
    context.read<BarcodeBloc>().add(const LoadBarcodeEvent());
    _setMaxBrightness();
  }

  @override
  void dispose() {
    dev.log(
      'BarcodeScreen disposed: resetting screen brightness',
      name: 'BarcodeScreen',
    );
    _resetBrightness();
    super.dispose();
  }

  Future<void> _setMaxBrightness() async {
    try {
      await ScreenBrightness.instance.setApplicationScreenBrightness(1.0);
    } catch (e) {
      debugPrint("Error setting screen brightness: $e");
    }
  }

  Future<void> _resetBrightness() async {
    try {
      await ScreenBrightness.instance.resetApplicationScreenBrightness();
    } catch (e) {
      debugPrint("Error resetting screen brightness: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final licenseProvider = context.watch<LicenseProvider>();

    return Scaffold(
      backgroundColor: isDark ? Colors.grey[900] : Colors.grey[50],
      appBar: AppBar(
        backgroundColor: isDark ? Colors.grey[900] : Colors.grey[50],
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            HugeIcons.strokeRoundedArrowLeft01,
            color: isDark ? Colors.white : Colors.black,
            size: 28,
          ),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
        title: tr(
          'Barcode',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
      ),
      body: SafeArea(
        minimum: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children:
              licenseProvider.isChecking &&
                  licenseProvider.licenseCheckResult == null
              ? [
                  const SizedBox(height: 100),
                  Center(
                    child: LoadingAnimationWidget.threeArchedCircle(
                      color: Theme.of(context).primaryColor,
                      size: 40,
                    ),
                  ),
                ]
              : licenseProvider.isBarcodeScanAccessible
              ? [
                  const SizedBox(height: 40),
                  tr(
                    'Your Employee QR Code',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  tr(
                    'Show this QR code to the supervisor\nto clock in/out instantly.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                  if (licenseProvider.barcodeScanStatus == 'TRIAL' &&
                      licenseProvider.barcodeScanDaysRemaining != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Trial: ${licenseProvider.barcodeScanDaysRemaining} days remaining',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                  BlocBuilder<BarcodeBloc, BarcodeState>(
                    builder: (context, state) {
                      if (state is BarcodeLoading || state is BarcodeInitial) {
                        return Center(
                          child: SizedBox(
                            height: 100,
                            child: Center(
                              child: LoadingAnimationWidget.threeArchedCircle(
                                color: Theme.of(context).primaryColor,
                                size: 40,
                              ),
                            ),
                          ),
                        );
                      } else if (state is BarcodeError) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 8.0,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.amber,
                                  size: 36,
                                ),
                                const SizedBox(height: 12),
                                tr(
                                  state.message,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.red[400],
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      } else if (state is BarcodeLoaded) {
                        return Center(
                          child: BarcodeWidget(
                            data: state.barcodeData,
                            barcode: Barcode.qrCode(),
                            width: 250,
                            height: 250,
                            style: const TextStyle(color: Colors.black),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                  const SizedBox(height: 24),
                  tr(
                    'Make sure the QR code is clearly visible\nand well-lit for best results.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ]
              : [
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(height: 40),
                        Icon(
                          HugeIcons.strokeRoundedQrCode,
                          size: 80,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                        const SizedBox(height: 24),
                        tr(
                          licenseProvider.errorMessage != null
                              ? 'License connection error'
                              : licenseProvider.isTrialWaiting
                              ? 'Barcode trial has not started yet'
                              : licenseProvider.barcodeScanStatus == 'EXPIRED'
                              ? 'Barcode license has expired'
                              : licenseProvider.barcodeScanStatus == 'SUSPENDED'
                              ? 'Barcode feature is suspended'
                              : 'Barcode feature is not available',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        tr(
                          licenseProvider.errorMessage != null
                              ? 'Could not connect to license server. Please check your internet connection or contact support.'
                              : licenseProvider.isTrialWaiting
                              ? 'Please wait until the trial starts.'
                              : licenseProvider.barcodeScanStatus == 'EXPIRED'
                              ? 'Please renew your subscription to continue using this feature.'
                              : 'Please contact your administrator for more information.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
        ),
      ),
    );
  }
}
