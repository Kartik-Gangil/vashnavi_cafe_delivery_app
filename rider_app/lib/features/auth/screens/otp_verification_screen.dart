import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/constants/order_constants.dart';
import 'package:rider_app/core/router/app_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/formatters.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';

// @req UI-OTP-01 @req DEC-08 @req FR-AUTH-03..07 Part 1 · 1.3 (6 boxes per DEC-08)
class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;
  String? _errorMessage;
  int _secondsLeft = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      OrderConstants.loginOtpLength,
      (_) => TextEditingController(),
    );
    _focusNodes = List.generate(
      OrderConstants.loginOtpLength,
      (_) => FocusNode(),
    );
    _secondsLeft = ref.read(appConfigProvider).loginResendCooldownSec;
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        setState(() => _secondsLeft = 0);
        t.cancel();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _enteredOtp => _controllers.map((c) => c.text).join();

  Future<void> _verify() async {
    final state = ref.read(riderStateProvider);
    if (!state.isOnlineConnectivity) {
      setState(() => _errorMessage = 'Connect to the internet to continue.');
      return;
    }

    final result = await ref
        .read(riderStateProvider.notifier)
        .verifyLoginOtpAsync(_enteredOtp);
    if (!mounted) return;

    if (!result.success) {
      if (result.statusCode == 403 || ref.read(riderStateProvider).accountInactive) {
        context.go(RoutePaths.accountInactive);
        return;
      }
      setState(() {
        _errorMessage =
            result.errorMessage ?? 'Invalid OTP code entered. Please try again.';
      });
      return;
    }
    setState(() => _errorMessage = null);
    context.go(homeOrOnboardingRoute(ref.read(riderStateProvider)));
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0) return;
    final state = ref.read(riderStateProvider);
    final res = await ref
        .read(riderStateProvider.notifier)
        .sendLoginOtpAsync(state.pendingMobileDigits);
    if (!mounted) return;
    if (!res.success) {
      setState(() {
        _errorMessage = res.errorMessage ?? 'Unable to resend OTP.';
      });
      return;
    }
    setState(() {
      _secondsLeft = ref.read(appConfigProvider).loginResendCooldownSec;
      _errorMessage = null;
    });
    _startTimer();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('OTP resent')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(riderStateProvider);
    final formattedMobile =
        AppFormatters.maskMobileWithSpacing(state.pendingMobileDigits);
    final canSubmit = _enteredOtp.length == OrderConstants.loginOtpLength;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_person_outlined,
                    size: 34,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Verify OTP',
                style: AppTypography.h1,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Enter the 6 digit code sent to\n$formattedMobile',
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(OrderConstants.loginOtpLength, (i) {
                  return SizedBox(
                    width: 44,
                    height: 54,
                    child: TextField(
                      controller: _controllers[i],
                      focusNode: _focusNodes[i],
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      maxLength: 1,
                      style: AppTypography.h3,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        counterText: '',
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                      onChanged: (val) {
                        if (_errorMessage != null) _errorMessage = null;
                        if (val.isNotEmpty &&
                            i < OrderConstants.loginOtpLength - 1) {
                          _focusNodes[i + 1].requestFocus();
                        } else if (val.isEmpty && i > 0) {
                          _focusNodes[i - 1].requestFocus();
                        }
                        setState(() {});
                      },
                    ),
                  );
                }),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _errorMessage!,
                  style: AppTypography.caption.copyWith(color: AppColors.danger),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Center(
                child: TextButton(
                  onPressed: _secondsLeft == 0 ? _resend : null,
                  child: Text(
                    _secondsLeft > 0
                        ? 'Resend OTP in 00:${_secondsLeft.toString().padLeft(2, '0')}'
                        : 'Resend OTP',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ElevatedButton(
                onPressed: canSubmit ? _verify : null,
                child: const Text('Verify OTP'),
              ),
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('Change Mobile Number'),
                ),
              ),
              if (!ref.watch(appConfigProvider).isLiveApiEnabled) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Demo OTP: enter any 6 digits (e.g. 123456) • 000000 simulates invalid OTP',
                  style: AppTypography.caption,
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
