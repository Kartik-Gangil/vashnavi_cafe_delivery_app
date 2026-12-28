import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rider_app/core/constants/order_constants.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/formatters.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/support_message.dart';

// @req UI-CHAT-01 @req FR-SUP-01..04 Screen N6 Support Hours Notice & Live Support Chat
class SupportChatScreen extends ConsumerStatefulWidget {
  const SupportChatScreen({super.key});

  @override
  ConsumerState<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends ConsumerState<SupportChatScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final state = ref.read(riderStateProvider);
    if (!state.isOnlineConnectivity) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connect to the internet to continue.')),
      );
      return;
    }
    final sent = ref
        .read(riderStateProvider.notifier)
        .sendSupportMessage(_controller.text);
    if (sent) {
      _controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(riderStateProvider);
    final config = ref.watch(appConfigProvider);
    final activeOrder = state.currentOrder;

    return Scaffold(
      appBar: AppBar(title: const Text('Contact Support')),
      body: Column(
        children: [
          if (!config.isSupportOpenNow && !config.is24x7Support)
            // @req FR-SUP-02 Screen N6: Outside-hours notice
            Container(
              width: double.infinity,
              color: AppColors.primarySoft,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Text(
                'Support hours: ${config.supportHoursLabel}. Leave a message and Admin will reply when open.',
                style: AppTypography.caption.copyWith(color: AppColors.primary),
              ),
            ),
          if (activeOrder != null)
            Container(
              width: double.infinity,
              color: AppColors.surfaceMuted,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 6,
              ),
              child: Text(
                'Active order context: ${activeOrder.displayNumber}',
                style: AppTypography.caption,
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: state.messages.length,
              itemBuilder: (context, index) {
                final msg = state.messages[index];
                final isRider = msg.sender == MessageSender.rider;
                return Align(
                  alignment:
                      isRider ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 290),
                    margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: isRider ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: isRider
                          ? null
                          : Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          msg.body,
                          style: AppTypography.body.copyWith(
                            color: isRider
                                ? AppColors.onPrimary
                                : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppFormatters.time12h(msg.createdAt),
                          style: AppTypography.caption.copyWith(
                            color: isRider
                                ? AppColors.onPrimary.withValues(alpha: 0.78)
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      maxLength: OrderConstants.chatMessageMaxLength,
                      decoration: const InputDecoration(
                        counterText: '',
                        hintText: 'Type your message...',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  SizedBox(
                    height: AppSpacing.minTapTarget,
                    width: AppSpacing.minTapTarget,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(padding: EdgeInsets.zero),
                      onPressed: _send,
                      child: const Icon(Icons.send_rounded, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
