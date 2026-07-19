import 'dart:developer' as dev;
import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:screen_brightness/screen_brightness.dart';
import '../../../CommonWidgets/core/language/translate_widget.dart';
import '../../../CommonWidgets/core/providers/language_provider.dart';
import '../../../CommonWidgets/core/providers/license_provider.dart';
import 'package:provider/provider.dart';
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
  bool _showAsQr = true;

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

  String catchTranslate(BuildContext context, String key) {
    final service = Provider.of<LanguageProvider>(context, listen: false);
    service.translate(key);
    return service.getCached(key) ?? key;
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

  Widget _buildTypeToggle(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[800] : Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildToggleOption(
            title: 'QR Code',
            isSelected: _showAsQr,
            isDark: isDark,
            onTap: () {
              setState(() {
                _showAsQr = true;
              });
            },
          ),
          _buildToggleOption(
            title: 'Barcode',
            isSelected: !_showAsQr,
            isDark: isDark,
            onTap: () {
              setState(() {
                _showAsQr = false;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildToggleOption({
    required String title,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? Colors.grey[700] : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: isSelected
                ? (isDark ? Colors.white : Colors.black)
                : Colors.grey,
          ),
        ),
      ),
    );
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
          'ID Code',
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
                  const SizedBox(height: 30),
                  tr(
                    'Your Employee ID Code',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  tr(
                    'Show this code to the supervisor\nto clock in/out instantly.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                  if (licenseProvider.barcodeScanStatus == 'TRIAL' &&
                      licenseProvider.barcodeScanDaysRemaining != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${catchTranslate(context, 'Trial')}: ${licenseProvider.barcodeScanDaysRemaining} ${catchTranslate(context, 'days remaining')}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  _buildTypeToggle(isDark),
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
                            barcode: _showAsQr
                                ? Barcode.qrCode()
                                : Barcode.code128(),
                            width: _showAsQr ? 240 : 270,
                            height: _showAsQr ? 240 : 120,
                            style: const TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                  const SizedBox(height: 32),
                  tr(
                    'Make sure the code is clearly visible\nand well-lit for best results.',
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
