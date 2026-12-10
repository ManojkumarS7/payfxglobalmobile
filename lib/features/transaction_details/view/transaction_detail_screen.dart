import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:payfxglobal/widgets/app_snackbar.dart';
import 'package:payfxglobal/utils/app_theme.dart';
import 'package:payfxglobal/widgets/custom_loading_indicator.dart';
import '../service/transaction_detail_service.dart';
import '../view_model/transaction_detail_view_model.dart';

class TransactionDetailScreen extends StatefulWidget {
  final dynamic transaction;

  const TransactionDetailScreen({
    super.key,
    required this.transaction,
  });

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  late TransactionDetailViewModel vm;

  // ---- Palette (Matched with Dashboard) ----
  static const Color _navy =  AppTheme.PrimaryColor;
  static const Color _ink = Color(0xFF0B1B3A);
  static const Color _accent = Color(0xFFFFC72C);
  static const Color _bg = Color(0xFFF5F7FB);
  static const String _font = 'Satoshi';

  @override
  void initState() {
    super.initState();
    vm = TransactionDetailViewModel(
      apiService: TransactionDetailApiService(),
    );
    vm.initializeTransaction(widget.transaction);
    vm.fetchPaymentDetails();
  }

  Future<void> _submitUtr() async {
    try {
      await vm.submitUtr();
      if (!mounted) return;
      AppSnackbar.show(context, 'UTR Submitted Successfully', success: true);
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.show(context, e.toString().replaceAll('Exception: ', ''), success: false);
    }
  }

  Future<void> _payNow() async {
    try {
      await vm.startOnlinePayment(
        onPaymentPending: () => AppSnackbar.show(context, 'Payment is pending'),
        onPaymentCancelled: () => AppSnackbar.show(context, 'Payment cancelled', success: false),
        onPaymentFailed: (msg) => AppSnackbar.show(context, msg, success: false),
        onPaymentSuccess: (orderId) => AppSnackbar.show(context, 'Payment Successful', success: true),
        onVerificationFailed: (msg) => AppSnackbar.show(context, msg, success: false),
      );
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.show(context, e.toString().replaceAll('Exception: ', ''), success: false);
    }
  }

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: vm,
      builder: (context, _) {
        if (vm.isLoadingDetails) {
          return const Scaffold(
            backgroundColor: _bg,
            body: Center(child: CustomLoadingIndicator()),
          );
        }

        if (vm.detailsError != null) {
          return Scaffold(
            backgroundColor: _bg,
            appBar: _buildAppBar(),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 64, color: Colors.redAccent),
                    const SizedBox(height: 16),
                    const Text('Something went wrong, please try again.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontFamily: _font, fontSize: 16, color: _ink, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 24),
                    _Pressable(
                      onTap: vm.fetchPaymentDetails,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                        decoration: BoxDecoration(color: _navy, borderRadius: BorderRadius.circular(30)),
                        child: const Text('Retry', style: TextStyle(fontFamily: _font, color: Colors.white, fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        int i = 0;
        return Scaffold(
          backgroundColor: _bg,
          appBar: _buildAppBar(),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FadeSlide(index: i++, child: _buildStageTrackerCard()),
                const SizedBox(height: 24),
                _FadeSlide(index: i++, child: _buildHeroHighlightCard()),
                const SizedBox(height: 24),
                _FadeSlide(index: i++, child: _buildTransactionDetailsSection()),
                const SizedBox(height: 24),
                _FadeSlide(index: i++, child: _buildBeneficiaryCard()),
                const SizedBox(height: 24),
                
                if (vm.existingUtr != null)
                  _FadeSlide(index: i++, child: _buildSubmittedUtrCard())
                else if (vm.showUtrInput)
                  _FadeSlide(index: i++, child: _buildUtrSection()),

                if (vm.showOnlinePaymentButton)
                  _FadeSlide(index: i++, child: _buildOnlinePaymentSection()),
                
                if (vm.isOffline && vm.isPending && vm.existingUtr == null) ...[
                   const SizedBox(height: 24),
                   _FadeSlide(index: i++, child: _buildOfflineInstructions()),
                ],

                if (vm.showDownloadButton) ...[
                   const SizedBox(height: 24),
                   _FadeSlide(index: i++, child: _buildReceiptNotice()),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _bg,
      elevation: 0,
      centerTitle: false,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _ink, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        'Details',
        style: TextStyle(fontFamily: _font, fontSize: 22, fontWeight: FontWeight.w800, color: _ink, letterSpacing: -0.5),
      ),
    );
  }

  Widget _buildStageTrackerCard() {
    final bool isTerminalError = vm.isFailed || vm.isCancelled || vm.isRefunded;

    final List<(String, String, IconData)> steps = vm.isOffline
        ? [
            ('Waiting for Payment', 'Transfer initiated, awaiting funds/UTR', Icons.schedule_rounded),
            ('Verifying Payment', 'UTR uploaded, verifying bank proof', Icons.verified_user_rounded),
            ('Processing', 'Funds verified, converting & preparing payout', Icons.sync_rounded),
            ('Payment Confirmed', 'Offline UTR submitted & confirmed', Icons.verified_rounded),
            ('Completed', 'Funds credited to recipient account', Icons.check_circle_rounded),
          ]
        : [
            ('Waiting for Payment', 'Transfer initiated, awaiting online payment', Icons.schedule_rounded),
            ('Processing', 'Payment received, converting & preparing payout', Icons.sync_rounded),
            ('Payment Confirmed', 'Online payment completed & confirmed', Icons.verified_rounded),
            ('Completed', 'Funds credited to recipient account', Icons.check_circle_rounded),
          ];

    int currentStep = 0;
    if (isTerminalError) {
      currentStep = 0;
    } else if (vm.isSuccess) {
      // Fill up to "Payment Confirmed"; keep "Completed" unfilled until payout API is integrated
      currentStep = steps.length - 2;
    } else if (vm.isOffline) {
      if (vm.isProcessing) {
        currentStep = 2;
      } else if (vm.existingUtr != null) {
        currentStep = 3;
      } else {
        currentStep = 0;
      }
    } else {
      if (vm.isProcessing) {
        currentStep = 1;
      } else {
        currentStep = 0;
      }
    }

    final double progressValue = isTerminalError
        ? 1.0
        : (currentStep + 1) / steps.length;
    final Color progressColor = isTerminalError ? vm.statusColor : _navy;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: _navy.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Text(
            'Transfer Stage Tracker',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontFamily: _font, fontSize: 16, fontWeight: FontWeight.w900, color: _ink),
                  ),
              const SizedBox(height: 10),

          GestureDetector(
            onTap: () => _showPaymentStatusModal(context),
            child:   const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Click here to view status',
                style: TextStyle(fontFamily: _font, fontSize: 11, fontWeight: FontWeight.w800, color: _navy),
              ),
              SizedBox(width: 4),
              Icon(Icons.arrow_forward_ios_rounded, size: 10, color: _navy),
            ],
          ),
          ),

          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progressValue,
              minHeight: 7,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
          ),
          if (isTerminalError) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: vm.statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Status: ${vm.statusLabel}',
                style: TextStyle(
                  fontFamily: _font,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: vm.statusColor,
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Column(
            children: List.generate(steps.length, (index) {
              final isPassed = index < currentStep;
              final isCurrent = index == currentStep;
              final textColor = isPassed || isCurrent ? _ink : Colors.grey.shade400;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: isPassed || isCurrent ? _navy : Colors.grey.shade100,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isCurrent ? _accent : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                        child: Icon(
                          steps[index].$3,
                          size: 16,
                          color: isPassed || isCurrent ? Colors.white : Colors.grey.shade400,
                        ),
                      ),
                      if (index < steps.length - 1)
                        Container(
                          width: 2,
                          height: 32,
                          color: index < currentStep ? _navy : Colors.grey.shade200,
                        ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            steps[index].$1,
                            style: TextStyle(
                              fontFamily: _font,
                              fontSize: 13.5,
                              fontWeight: isCurrent || isPassed ? FontWeight.w800 : FontWeight.w600,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            steps[index].$2,
                            style: TextStyle(
                              fontFamily: _font,
                              fontSize: 11,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (index < steps.length - 1) const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  void _showPaymentStatusModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Payment Status Details', style: TextStyle(fontFamily: _font, fontSize: 18, fontWeight: FontWeight.w900, color: _ink)),
                IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
              ],
            ),
            const SizedBox(height: 16),
            Text('Current Status: ${vm.statusLabel}', style: TextStyle(fontFamily: _font, fontSize: 14, fontWeight: FontWeight.w800, color: vm.statusColor)),
            const SizedBox(height: 8),
            const Text(
              'Your remittance is monitored in real-time. Once compliance verification and UTR checks are complete, funds are securely disbursed to the beneficiary account.',
              style: TextStyle(fontFamily: _font, fontSize: 12.5, color: Colors.grey, height: 1.4),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navy,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close', style: TextStyle(fontFamily: _font, color: Colors.white, fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroHighlightCard() {
    final utr = vm.existingUtr ?? vm.txData['utr_number']?.toString() ?? 'Pending / Not Assigned';
    final paymentMode = vm.paymentType.isNotEmpty ? vm.paymentType.toUpperCase() : 'OFFLINE';
    final dateStr = vm.transactionCreatedAt != null
        ? DateFormat('dd MMM yyyy, hh:mm a').format(vm.transactionCreatedAt!)
        : (vm.date.isNotEmpty ? vm.date : '—');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppTheme.PrimaryColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Transfer Overview',
                style: TextStyle(fontFamily: _font, color:_navy, fontSize: 13, fontWeight: FontWeight.w700),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  paymentMode,
                  style: const TextStyle(fontFamily: _font, color: _ink, fontSize: 10, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('You sent', style: TextStyle(fontFamily: _font, color: _navy, fontSize: 11, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    '₹${vm.sendAmount.toStringAsFixed(2)} ${vm.sendCurrency}',
                    style: const TextStyle(fontFamily: _font, color: AppTheme.TextColor, fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              Container(width: 1, height: 35, color: _navy),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${vm.recipientCurrency} gets', style: const TextStyle(fontFamily: _font, color: _navy, fontSize: 11, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    '${vm.recipientCurrency} ${vm.recipientAmount.toStringAsFixed(2)}',
                    style: const TextStyle(fontFamily: _font, color: AppTheme.TextColor, fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(color: Colors.white24, height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('UTR NUMBER', style: TextStyle(fontFamily: _font, color: _navy, fontSize: 10, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(
                      utr,
                      style: const TextStyle(fontFamily: _font, color: AppTheme.TextColor, fontSize: 13, fontWeight: FontWeight.w800),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('DATE', style: TextStyle(fontFamily: _font, color: _navy, fontSize: 10, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(
                    dateStr,
                    style: const TextStyle(fontFamily: _font, color: AppTheme.TextColor, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionDetailsSection() {
    final utr = vm.existingUtr ?? vm.txData['utr_number']?.toString() ?? 'N/A';
    final dateStr = vm.transactionCreatedAt != null
        ? DateFormat('dd MMM yyyy, hh:mm a').format(vm.transactionCreatedAt!)
        : (vm.date.isNotEmpty ? vm.date : '—');
    final payerName = vm.sender['name']?.toString() ?? '—';
    final exchangeRateStr = vm.exchangeRate > 0
        ? '1 ${vm.sendCurrency} = ${vm.exchangeRate.toStringAsFixed(4)} ${vm.recipientCurrency}'
        : '—';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: _navy.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: _bg, width: 2)),
            ),
            child: const Row(
              children: [
                Icon(Icons.receipt_long_rounded, color: _navy, size: 20),
                SizedBox(width: 10),
                Text('Transaction Details', style: TextStyle(fontFamily: _font, fontSize: 16, fontWeight: FontWeight.w800, color: _ink)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _summaryRow('Reference number', vm.referenceNumber),
                const SizedBox(height: 12),
                _summaryRow('Date & time', dateStr),
                const SizedBox(height: 12),
                _summaryRow('Payer name', payerName),
                const SizedBox(height: 12),
                _summaryRow('Amount sent', '₹${vm.sendAmount.toStringAsFixed(2)} ${vm.sendCurrency}'),
                const SizedBox(height: 12),
                _summaryRow('Exchange rate', exchangeRateStr),
                const SizedBox(height: 12),
                _summaryRow('Recipient gets', '${vm.recipientCurrency} ${vm.recipientAmount.toStringAsFixed(2)}'),
                const SizedBox(height: 12),
                _summaryRow('Payment method', vm.paymentType.toUpperCase()),
                const SizedBox(height: 12),
                _summaryRow('UTR number', utr),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(height: 1, color: _bg, thickness: 2),
                ),
                _summaryRow('Total Payable', '₹${vm.totalPayable.toStringAsFixed(2)}', isBold: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontFamily: _font, fontSize: 14, fontWeight: isBold ? FontWeight.w800 : FontWeight.w600, color: isBold ? _ink : Colors.grey.shade600)),
        Text(value, style: TextStyle(fontFamily: _font, fontSize: 14, fontWeight: FontWeight.w800, color: isBold ? _navy : _ink)),
      ],
    );
  }

  Widget _buildDetailSection({required String title, required IconData icon, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: _navy.withOpacity(0.05), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: _navy),
              const SizedBox(width: 12),
              Text(title, style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800, fontSize: 16, color: _ink)),
            ],
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _infoTile(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontFamily: _font, color: Colors.grey.shade500, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(16)),
            child: Text(value, style: const TextStyle(fontFamily: _font, fontSize: 14, fontWeight: FontWeight.w700, color: _ink)),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmittedUtrCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFFE5F8E0),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFBFEAB8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Color(0xFF0F7B4F), size: 20),
              SizedBox(width: 8),
              Text('UTR Submitted', style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w800, color: Color(0xFF0F7B4F))),
            ],
          ),
          const SizedBox(height: 12),
          Text(vm.existingUtr!, style: const TextStyle(fontFamily: _font, fontSize: 20, fontWeight: FontWeight.w800, color: _ink, letterSpacing: 1)),
        ],
      ),
    );
  }

  Widget _buildUtrSection() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6E5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFE0A3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Submit UTR Number', style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w800, fontSize: 17, color: _ink)),
          const SizedBox(height: 8),
          Text('Complete the bank transfer and enter the UTR number to proceed.', style: TextStyle(fontFamily: _font, fontSize: 13, color: Colors.grey.shade700, height: 1.4)),
          const SizedBox(height: 20),
          
          if (vm.transactionCreatedAt != null) ...[
            if (vm.isExpired) _buildExpiredBadge() else _buildCountdownBadge(),
            const SizedBox(height: 20),
          ],

    TextSelectionTheme(
    data: TextSelectionThemeData(
    selectionColor: AppTheme.PrimaryColor.withValues(alpha: 0.3),
    // Bubble drag handles color
    selectionHandleColor: AppTheme.PrimaryColor,
    // Flashing input cursor line color
    cursorColor: AppTheme.PrimaryColor,
    ),
    child:TextField(
            controller: vm.utrController,
            textCapitalization: TextCapitalization.characters,
            style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w700, color: _ink),
            decoration: InputDecoration(
              hintText: 'Enter 12 or 16 digit UTR',
              hintStyle: TextStyle(fontFamily: _font, color: Colors.grey.shade400, fontWeight: FontWeight.w500),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _accent, width: 2)),
            ),
          ),
    ),
          const SizedBox(height: 16),
          _Pressable(
            onTap: vm.utrSubmitting ? null : _submitUtr,
            child: Container(
              width: double.infinity,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _navy,
                borderRadius: BorderRadius.circular(30),
              ),
              child: vm.utrSubmitting 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : const Text('Submit UTR', style: TextStyle(fontFamily: _font, fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOnlinePaymentSection() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFBAE6FD)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Complete Payment', style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w800, fontSize: 17, color: _ink)),
          const SizedBox(height: 8),
          Text('Your payment is pending. Please complete the transaction to proceed.', style: TextStyle(fontFamily: _font, fontSize: 13, color: Colors.grey.shade700, height: 1.4)),
          const SizedBox(height: 20),
          
          if (vm.transactionCreatedAt != null) ...[
            if (vm.isExpired) _buildExpiredBadge() else _buildCountdownBadge(),
            const SizedBox(height: 20),
          ],

          _Pressable(
            onTap: vm.isProcessingPayment ? null : _payNow,
            child: Container(
              width: double.infinity,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _navy,
                borderRadius: BorderRadius.circular(30),
              ),
              child: vm.isProcessingPayment 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : const Text('Pay Now', style: TextStyle(fontFamily: _font, fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountdownBadge() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.red.withOpacity(0.08), borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, color: Colors.redAccent, size: 22),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Time Remaining', style: TextStyle(fontFamily: _font, fontSize: 11, fontWeight: FontWeight.w800, color: Colors.redAccent.withOpacity(0.7))),
              Text(vm.formatDuration(vm.remainingTime), style: const TextStyle(fontFamily: _font, fontSize: 18, fontWeight: FontWeight.w900, color: Colors.redAccent, letterSpacing: 1.5)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExpiredBadge() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.red.withOpacity(0.08), borderRadius: BorderRadius.circular(16)),
      child: const Row(
        children: [
          Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 22),
          SizedBox(width: 12),
          Text('48-HOUR WINDOW EXPIRED', style: TextStyle(fontFamily: _font, fontSize: 13, fontWeight: FontWeight.w900, color: Colors.redAccent)),
        ],
      ),
    );
  }

  Widget _buildBeneficiaryCard() {
    final name = vm.receiver['name']?.toString().trim() ?? '-';
    final bank = vm.receiver['bank_name']?.toString().trim() ?? '';
    final account = vm.receiver['account_number']?.toString().trim() ?? '';
    final country = vm.receiver['country']?.toString().trim() ?? '';
    final subtitleParts = [
      if (bank.isNotEmpty) bank,
      if (account.isNotEmpty) 'A/C $account',
      if (country.isNotEmpty) country,
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: _navy.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _navy.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.account_balance_rounded, color: _navy, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Beneficiary',
                  style: TextStyle(fontFamily: _font, fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 3),
                Text(
                  name,
                  style: const TextStyle(fontFamily: _font, fontSize: 16, fontWeight: FontWeight.w900, color: _ink),
                ),
                if (subtitleParts.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitleParts.join(' • '),
                    style: TextStyle(fontFamily: _font, fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineInstructions() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: _navy.withOpacity(0.05), blurRadius: 14)]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Action Required', style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w800, fontSize: 16, color: Colors.redAccent)),
          const SizedBox(height: 8),
          const Text('Transfer instructions sent to your email. You can also download them here:', style: TextStyle(fontFamily: _font, fontSize: 13, color: _ink, height: 1.4)),
          const SizedBox(height: 16),
          _Pressable(
            onTap: vm.downloadInstructions,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(color: _accent.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.file_download_outlined, color: _navy, size: 20),
                  SizedBox(width: 8),
                  Text('Download Instructions', style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w800, color: _navy, fontSize: 13)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptNotice() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: _accent.withOpacity(0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _accent.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Verification in Progress', style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w800, fontSize: 16, color: _ink)),
          const SizedBox(height: 10),
          Text(
            'We have received your UTR. Your payment is being verified. The final receipt will be sent to your email and available here once processed.',
            style: TextStyle(fontFamily: _font, fontSize: 14, color: _ink.withOpacity(0.8), height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _FadeSlide extends StatelessWidget {
  final Widget child;
  final int index;
  const _FadeSlide({required this.child, this.index = 0});
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 400 + index * 80),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, 20 * (1 - value)), child: child),
      ),
      child: child,
    );
  }
}

class _Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const _Pressable({required this.child, this.onTap});
  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
