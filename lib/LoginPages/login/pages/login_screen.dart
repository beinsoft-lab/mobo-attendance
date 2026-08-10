import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';

import '../../credetials/pages/credential_page.dart';
import '../bloc/login_bloc.dart';

/// Resolves the company bootstrap configuration before showing credentials.
class LoginScreen extends StatelessWidget {
  /// Creates the company-locked login entry screen.
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LoginBloc()..add(const BootstrapRequested()),
      child: BlocBuilder<LoginBloc, LoginState>(
        builder: (context, state) {
          final config = state.config;
          if (state.isReady && config != null) {
            return CredentialsPage(
              bootstrapConfig: config,
              bootstrapWarning: state.message,
            );
          }

          if (state.status == LoginBootstrapStatus.failure) {
            return _BootstrapStatusScreen(
              message:
                  state.message ??
                  'Unable to load company settings. Please try again.',
              onRetry: () {
                context.read<LoginBloc>().add(const BootstrapRetried());
              },
            );
          }

          return const _BootstrapStatusScreen();
        },
      ),
    );
  }
}

/// Displays a safe loading or retry state while company settings are resolved.
class _BootstrapStatusScreen extends StatelessWidget {
  /// Creates a bootstrap status screen.
  const _BootstrapStatusScreen({this.message, this.onRetry});

  /// Friendly blocking message shown after a failed request.
  final String? message;

  /// Manual retry callback; absent while the request is loading.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFailure = message != null;

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[950] : Colors.grey[50],
          image: DecorationImage(
            image: const AssetImage('assets/background.png'),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(
              isDark ? Colors.black : Colors.white,
              BlendMode.dstATop,
            ),
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        'assets/attendance-icon.png',
                        height: 34,
                        width: 34,
                        errorBuilder: (_, __, ___) => const Icon(
                          HugeIcons.strokeRoundedTask01,
                          color: Color(0xFFC03355),
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'mobo attendance',
                        style: TextStyle(
                          fontFamily: 'Yaro',
                          color: Colors.white,
                          fontSize: 24,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 48),
                  if (isFailure)
                    const Icon(
                      HugeIcons.strokeRoundedAlertCircle,
                      color: Colors.white,
                      size: 52,
                    )
                  else
                    LoadingAnimationWidget.fourRotatingDots(
                      color: Colors.white,
                      size: 54,
                    ),
                  const SizedBox(height: 24),
                  Text(
                    isFailure
                        ? 'Company Settings Unavailable'
                        : 'Preparing Login',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    message ?? 'Loading your company connection settings...',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.manrope(
                      color: Colors.white70,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  if (onRetry != null) ...[
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: onRetry,
                        icon: const Icon(HugeIcons.strokeRoundedRefresh),
                        label: const Text('Retry'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (isFailure)
                    Text(
                      'If this continues, contact your administrator.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.manrope(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
