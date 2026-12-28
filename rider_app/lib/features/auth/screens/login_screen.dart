import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/constants/order_constants.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';

// @req UI-LOGIN-01 @req FR-AUTH-01 @req FR-AUTH-02 @req DEC-19 Part 1 · 1.2 Login
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late final TextEditingController _phoneController;
  String? _errorText;
  late final TapGestureRecognizer _termsRecognizer;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(riderStateProvider).pendingMobileDigits;
    _phoneController = TextEditingController(
      text: initial == '9876543210' ? '' : initial,
    );
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () {
        if (mounted) {
          context.push(RoutePaths.legalDoc('terms'));
        }
      };
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  bool get _isValidTenDigits =>
      _phoneController.text.length == OrderConstants.mobileDigitsLength;

  Future<void> _onSubmit() async {
    final state = ref.read(riderStateProvider);
    if (!state.isOnlineConnectivity) {
      setState(() => _errorText = 'Connect to the internet to continue.');
      return;
    }

    final result = await ref
        .read(riderStateProvider.notifier)
        .sendLoginOtpAsync(_phoneController.text);
    if (!mounted) return;

    if (result.success) {
      setState(() => _errorText = null);
      context.push(RoutePaths.otp);
    } else if (result.statusCode == 403 ||
        result.errorCode == 'ACCOUNT_INACTIVE') {
      context.go(RoutePaths.accountInactive);
    } else {
      setState(() {
        _errorText = result.errorMessage ??
            'This number is not registered. Contact the restaurant admin.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.xxl),
              Center(
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.smartphone_rounded,
                    size: 34,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Welcome Back!',
                style: AppTypography.h1,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Login to continue',
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxl),
              Text(
                'Mobile Number',
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.number,
                maxLength: OrderConstants.mobileDigitsLength,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '9876543210',
                  errorText: _errorText,
                  prefixIcon: Container(
                    width: 60,
                    alignment: Alignment.center,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: const BoxDecoration(
                      border: Border(
                        right: BorderSide(color: AppColors.border),
                      ),
                    ),
                    child: Text(
                      OrderConstants.indiaCountryCode,
                      style: AppTypography.title,
                    ),
                  ),
                ),
                onChanged: (_) {
                  if (_errorText != null) _errorText = null;
                  setState(() {});
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton(
                onPressed: _isValidTenDigits ? _onSubmit : null,
                child: const Text('Continue'),
              ),
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: Text.rich(
                  TextSpan(
                    text: 'By continuing, you agree to our ',
                    style: AppTypography.caption,
                    children: [
                      TextSpan(
                        text: 'Terms & Conditions',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                        ),
                        recognizer: _termsRecognizer,
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Text(
                  'Demo numbers: 9876543210 (valid) • 9999900000 (unregistered) • 9999900009 (inactive)',
                  style: AppTypography.caption,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
