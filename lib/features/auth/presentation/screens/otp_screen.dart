import 'dart:async';
 
import 'package:animate_do/animate_do.dart';
import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/routing/routes.dart';
import 'package:chattyapp/core/theme/app_colors.dart';
import 'package:chattyapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:chattyapp/features/auth/presentation/bloc/auth_event.dart';
import 'package:chattyapp/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pinput/pinput.dart';

import '../../../../core/services/app_logging_service.dart';

class OtpScreen extends StatefulWidget {
  final String verificationId;
  final String phoneNumber;
  const OtpScreen({
    super.key,
    required this.verificationId,
    required this.phoneNumber,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();
  Timer? _timer;
  int _remainingSeconds = 60;
  bool _canResend = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
    // Auto-focus the OTP field
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _otpFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    _otpFocusNode.dispose();
    super.dispose();
  }

  void _startTimer() {
    _canResend = false;
    _remainingSeconds = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        } else {
          _canResend = true;
          timer.cancel();
        }
      });
    });
  }

  void _resendOtp() {
    if (_canResend) {
      context.read<AuthBloc>().add(SignInWithPhoneNumberEvent(widget.phoneNumber));
      _startTimer();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('OTP resent successfully'),
          backgroundColor: AppColor.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _verifyOtp() {
    String otp = _otpController.text.trim();
    if (otp.length == 6) {
      context.read<AuthBloc>().add(VerifyOtpEvent(verificationId: widget.verificationId, otp: otp));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter a valid 6-digit code'),
          backgroundColor: AppColor.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final defaultPinTheme = PinTheme(
      width: 56,
      height: 60,
      textStyle: AppTextStyles.h3.copyWith(
        fontWeight: FontWeight.bold,
        color: AppColor.textPrimary,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColor.primary.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyWith(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColor.primary, width: 2),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        boxShadow: [
          BoxShadow(
            color: AppColor.primary.withOpacity(0.2),
            blurRadius: 8,
            spreadRadius: 0,
          ),
        ],
      ),
    );

    final submittedPinTheme = defaultPinTheme.copyWith(
      decoration: BoxDecoration(
        color: AppColor.accent.withOpacity(0.1),
        border: Border.all(color: AppColor.accent),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify your number'),
        elevation: 0,
      ),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          AppLogging.logInfo('OTP Screen State: ${state.runtimeType}');
          if (state is AuthAuthenticated) {
            Navigator.pushNamedAndRemoveUntil(
              context,
              Routes.homeScreen,
              (route) => false,
            );
          } else if (state is AuthUserInfoNeeded) {
            Navigator.pushNamedAndRemoveUntil(
              context,
              Routes.userInfoScreen,
              (route) => false,
            );
          } else if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColor.error,
                behavior: SnackBarBehavior.floating,
                action: SnackBarAction(
                  label: 'Dismiss',
                  textColor: Colors.white,
                  onPressed: () {},
                ),
              ),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Header
                  FadeInDown(
                    duration: const Duration(milliseconds: 600),
                    child: Column(
                      children: [
                        // Icon
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            color: AppColor.accent.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.sms_outlined,
                            size: 48,
                            color: AppColor.accent,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        Text(
                          'Enter verification code',
                          style: AppTextStyles.h3.copyWith(
                            color: AppColor.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        Text(
                          'We sent a 6-digit code to',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColor.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xs),

                        Text(
                          widget.phoneNumber,
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: AppColor.primary,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),

                  // OTP Input
                  FadeInUp(
                    duration: const Duration(milliseconds: 600),
                    delay: const Duration(milliseconds: 200),
                    child: Pinput(
                      length: 6,
                      controller: _otpController,
                      focusNode: _otpFocusNode,
                      enabled: !isLoading,
                      defaultPinTheme: defaultPinTheme,
                      focusedPinTheme: focusedPinTheme,
                      submittedPinTheme: submittedPinTheme,
                      errorPinTheme: defaultPinTheme.copyWith(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: AppColor.error),
                          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                        ),
                      ),
                      onCompleted: (pin) => _verifyOtp(),
                      autofocus: true,
                      showCursor: true,
                      cursor: Container(
                        width: 2,
                        height: 24,
                        color: AppColor.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Timer and Resend
                  FadeIn(
                    duration: const Duration(milliseconds: 600),
                    delay: const Duration(milliseconds: 400),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (!_canResend) ...[
                          Icon(
                            Icons.timer_outlined,
                            size: 20,
                            color: AppColor.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            'Resend code in $_remainingSeconds seconds',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColor.textSecondary,
                            ),
                          ),
                        ] else ...[
                          TextButton.icon(
                            onPressed: isLoading ? null : _resendOtp,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Resend Code'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColor.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Verify button
                  FadeInUp(
                    duration: const Duration(milliseconds: 600),
                    delay: const Duration(milliseconds: 600),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : _verifyOtp,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                          ),
                        ),
                        child: isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : Text(
                                'VERIFY',
                                style: AppTextStyles.button,
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
