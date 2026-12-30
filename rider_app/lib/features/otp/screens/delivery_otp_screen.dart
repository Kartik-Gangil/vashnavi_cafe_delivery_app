import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/constants/order_constants.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/formatters.dart';
import 'package:rider_app/core/widgets/brand_illustrations.dart';
import 'package:rider_app/core/widgets/state_views.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/order.dart';
import 'package:rider_app/features/orders/widgets/quick_actions_row.dart';

// @req UI-OTP-02 @req UI-FLOW-02 @req FR-OTP-03..09 @req FR-PAY-02 Part 2 · 6 Enter Delivery OTP (+ N3 COD & N4 Locked)
class DeliveryOtpScreen extends ConsumerStatefulWidget {
  const DeliveryOtpScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<DeliveryOtpScreen> createState() => _DeliveryOtpScreenState();
}

class _DeliveryOtpScreenState extends ConsumerState<DeliveryOtpScreen> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;
  String? _errorText;
  bool _isVerifying = false;
  int _cooldownSec = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      OrderConstants.deliveryOtpLength,
      (_) => TextEditingController(),
    );
    _focusNodes = List.generate(
      OrderConstants.deliveryOtpLength,
      (_) => FocusNode(),
    );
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

  String get _otp => _controllers.map((c) => c.text).join();

  void _startCooldown() {
    _timer?.cancel();
    setState(
      () => _cooldownSec = ref.read(appConfigProvider).otpResendCooldownSec,
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_cooldownSec <= 1) {
        setState(() => _cooldownSec = 0);
        t.cancel();
      } else {
        setState(() => _cooldownSec--);
      }
    });
  }

  Future<void> _verify(Order order) async {
    if (_isVerifying) return;
    setState(() {
      _isVerifying = true;
      _errorText = null;
    });
    final result = await ref
        .read(riderStateProvider.notifier)
        .verifyDeliveryOtpAsync(order.id, _otp);
    if (!mounted) return;
    if (result.success) {
      context.pushReplacement(RoutePaths.deliverySuccess(order.id));
      return;
    }
    if (result.errorCode == 'INVALID_OTP') {
      for (final c in _controllers) {
        c.clear();
      }
      _focusNodes.first.requestFocus();
    }
    setState(() {
      _isVerifying = false;
      if (result.errorCode == 'OFFLINE') {
        _errorText = 'Connect to the internet to continue.';
      } else if (result.errorCode == 'CASH_NOT_CONFIRMED') {
        _errorText = 'Confirm COD cash collection first.';
      } else if (result.errorCode == 'INVALID_OTP') {
        _errorText =
            'Invalid OTP. Please ask the customer to check their order screen.';
      } else if (result.locked) {
        _errorText =
            result.errorMessage ?? 'Too many wrong attempts. Contact support.';
      } else if (result.errorMessage != null) {
        _errorText = result.errorMessage;
      } else {
        _errorText = 'Invalid OTP. ${result.attemptsLeft ?? 0} attempts left.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(riderStateProvider);
    final config = ref.watch(appConfigProvider);
    final order = state.heldOrders.where((o) => o.id == widget.orderId).firstOrNull;

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Delivery Verification')),
        body: const EmptyStateView(
          icon: Icons.verified_user_outlined,
          title: 'Order not active',
          subtitle: 'This order has already been completed or updated.',
        ),
      );
    }

    final needsCodConfirm =
        order.paymentType == PaymentType.cod && !order.cashCollected;
    final canTapVerify = !_isVerifying &&
        !order.otpLocked &&
        !needsCodConfirm &&
        _otp.length == OrderConstants.deliveryOtpLength;
    final resendsRemaining = config.otpResendMax - order.otpResendCount;

    return Scaffold(
      appBar: AppBar(title: const Text('Delivery Verification')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: OtpShieldIllustration()),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Enter OTP',
              style: AppTypography.h1,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'Ask ${order.customerName} for the 4-digit OTP to complete delivery (${order.displayNumber})',
              style: AppTypography.body.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),

            // @req FR-PAY-02 Screen N3: COD Cash Collection Prompt
            if (order.paymentType == PaymentType.cod)
              Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: order.cashCollected
                      ? AppColors.successBg
                      : AppColors.warningBg,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Collect ${AppFormatters.currency(order.codAmount)} in cash',
                      style: AppTypography.title.copyWith(
                        color: order.cashCollected
                            ? AppColors.successText
                            : AppColors.warningText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Material(
                      type: MaterialType.transparency,
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: order.cashCollected,
                        onChanged: order.cashCollected
                            ? null
                            : (_) {
                                ref
                                    .read(riderStateProvider.notifier)
                                    .confirmCashCollected(order.id);
                              },
                        title: const Text('Cash collected'),
                      ),
                    ),
                  ],
                ),
              ),

            // @req FR-OTP-06 Screen N4: OTP Locked State
            if (order.otpLocked)
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.dangerBg,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      color: AppColors.dangerText,
                      size: 32,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Too many wrong attempts. Contact support.',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.dangerText,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ElevatedButton(
                      onPressed: () => context.push(RoutePaths.supportChat),
                      child: const Text('Contact Support'),
                    ),
                  ],
                ),
              )
            else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(OrderConstants.deliveryOtpLength, (i) {
                  return SizedBox(
                    width: 58,
                    height: 62,
                    child: TextField(
                      controller: _controllers[i],
                      focusNode: _focusNodes[i],
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      maxLength: 1,
                      style: AppTypography.h2,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        counterText: '',
                        contentPadding: EdgeInsets.symmetric(vertical: 14),
                      ),
                      onChanged: (val) {
                        if (_errorText != null) _errorText = null;
                        if (val.isNotEmpty &&
                            i < OrderConstants.deliveryOtpLength - 1) {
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
              if (_errorText != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _errorText!,
                  style: AppTypography.caption.copyWith(color: AppColors.danger),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Center(
                child: Column(
                  children: [
                    Text("Didn't get OTP?", style: AppTypography.caption),
                    TextButton(
                      onPressed: (_cooldownSec == 0 && resendsRemaining > 0)
                          ? () {
                              if (!state.isOnlineConnectivity) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Connect to the internet to continue.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              ref
                                  .read(riderStateProvider.notifier)
                                  .resendDeliveryOtp(order.id);
                              _startCooldown();
                            }
                          : null,
                      child: Text(
                        _cooldownSec > 0
                            ? 'Resend OTP  00:${_cooldownSec.toString().padLeft(2, '0')}'
                            : 'Resend OTP ($resendsRemaining left)',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ElevatedButton(
                onPressed: canTapVerify ? () => _verify(order) : null,
                child: _isVerifying
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : const Text('Verify OTP'),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: TextButton(
                onPressed: () => showCancelDeliveryModal(context, ref, order),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                child: const Text('Cancel Delivery'),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            if (!config.isLiveApiEnabled)
              Text(
                'Demo delivery OTP: 8421',
                style: AppTypography.caption,
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}
