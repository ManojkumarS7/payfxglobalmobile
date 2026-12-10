import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:payfxglobal/widgets/app_snackbar.dart';
import 'package:payfxglobal/widgets/custom_loading_indicator.dart';
import '../../../utils/app_theme.dart';
import '../service/transaction_history_service.dart';
import '../transaction_item/transaction_item.dart';
import '../view_model/transaction_history_view_model.dart';

class TransactionHistoryScreen extends StatefulWidget {
  final int userId;

  const TransactionHistoryScreen({
    super.key,
    required this.userId,
  });

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  late TransactionHistoryViewModel vm;

  static const Color _navy = AppTheme.PrimaryColor;
  static const Color _ink = Color(0xFF0B1B3A);
  static const Color _accent = Color(0xFFFFC72C);
  static const String _font = 'Satoshi';

  static const Color _successColor = Color(0xFF10B981);
  static const Color _pendingColor = Color(0xFFFFC72C);
  static const Color _failedColor = Colors.redAccent;

  @override
  void initState() {
    super.initState();
    vm = TransactionHistoryViewModel(
      apiService: TransactionHistoryApiService(),
    );
    vm.fetchTransactions(userId: widget.userId);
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
        if (vm.errorMessage != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            AppSnackbar.show(context, vm.errorMessage!, success: false);
            vm.errorMessage = null;
          });
        }

        return Scaffold(
          backgroundColor: Colors.white,

          body: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark,
            child: SafeArea(
              top: true,
              child: RefreshIndicator(
                color: _accent,
                onRefresh: () => vm.fetchTransactions(userId: widget.userId),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: Column(
                          children: [
                            _FadeSlide(index: 0, child: _buildSearchBar()),
                            const SizedBox(height: 16),
                            _FadeSlide(index: 1, child: _buildReferenceFiltersRow()),
                            const SizedBox(height: 16),
                            // _FadeSlide(index: 2, child: _buildSummaryStats()),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ),
                    if (vm.isLoading)
                      const SliverFillRemaining(child: Center(child: CustomLoadingIndicator()))
                    else if (vm.filteredTransactions.isEmpty)
                      SliverFillRemaining(child: _buildEmptyState())
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              return _FadeSlide(
                                index: index + 3,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: _buildTransactionCard(vm.filteredTransactions[index]),
                                ),
                              );
                            },
                            childCount: vm.filteredTransactions.length,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: _navy.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),

      child: TextSelectionTheme(
        data: TextSelectionThemeData(
          selectionColor: AppTheme.PrimaryColor.withValues(alpha: 0.3),
          // Bubble drag handles color
          selectionHandleColor: AppTheme.PrimaryColor,
          // Flashing input cursor line color
          cursorColor: AppTheme.PrimaryColor,
        ),
        child: TextField(
        onChanged: vm.updateSearchQuery,
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: 'Search Transactions',
          hintStyle: TextStyle(fontFamily: _font, color: Colors.grey[400], fontSize: 14, fontWeight: FontWeight.w500),
          prefixIcon: Icon(Icons.search_rounded, color: Colors.grey[400], size: 22),
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
        style: const TextStyle(fontFamily: _font, fontSize: 14, color: _ink, fontWeight: FontWeight.w600),
      ),
      ),
    );
  }

  Widget _buildReferenceFiltersRow() {
    return Row(
      children: [
        _Pressable(
          onTap: _showMonthPickerSheet,
          child: _buildDropdownChip(vm.selectedMonth ?? 'Month', Icons.keyboard_arrow_down_rounded),
        ),
        const Spacer(),
        _Pressable(
          onTap: _showCategoryPickerSheet,
          child: _buildDropdownChip(vm.selectedCategory ?? 'Categories', Icons.keyboard_arrow_down_rounded),
        ),
        const Spacer(),
        _Pressable(
          onTap: _showAdvancedFiltersSheet,
          child: _buildDropdownChip('Filters', Icons.keyboard_arrow_down_rounded),
        ),
      ],
    );
  }

  void _showMonthPickerSheet() {
    final months = ['All Months', 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Month', style: TextStyle(fontFamily: _font, fontSize: 18, fontWeight: FontWeight.w900, color: _ink)),
            const SizedBox(height: 16),
            SizedBox(
              height: 300,
              child: ListView.builder(
                itemCount: months.length,
                itemBuilder: (context, index) {
                  final m = months[index];
                  final isSelected = (vm.selectedMonth ?? 'All Months') == m;
                  return ListTile(
                    title: Text(m, style: TextStyle(fontFamily: _font, fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600, color: isSelected ? _navy : _ink)),
                    trailing: isSelected ? const Icon(Icons.check_rounded, color: _navy) : null,
                    onTap: () {
                      vm.updateMonth(m);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCategoryPickerSheet() {
    final categories = ['All Categories', 'Online', 'Offline'];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Category', style: TextStyle(fontFamily: _font, fontSize: 18, fontWeight: FontWeight.w900, color: _ink)),
            const SizedBox(height: 16),
            ...categories.map((cat) {
              final isSelected = (vm.selectedCategory ?? 'All Categories') == cat;
              return ListTile(
                title: Text(cat, style: TextStyle(fontFamily: _font, fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600, color: isSelected ? _navy : _ink)),
                trailing: isSelected ? const Icon(Icons.check_rounded, color: _navy) : null,
                onTap: () {
                  vm.updateCategory(cat);
                  Navigator.pop(context);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showAdvancedFiltersSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Filter Transactions', style: TextStyle(fontFamily: _font, fontSize: 18, fontWeight: FontWeight.w900, color: _ink)),
              const SizedBox(height: 16),
              const Text('Payment Status', style: TextStyle(fontFamily: _font, fontSize: 14, fontWeight: FontWeight.w800, color: Colors.grey)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['All', 'Success', 'Pending', 'Failed'].map((status) {
                  final isSelected = vm.selectedStatus == status;
                  return ChoiceChip(
                    label: Text(status),
                    selected: isSelected,
                    selectedColor: _navy.withValues(alpha: 0.2),
                    labelStyle: TextStyle(color: isSelected ? _navy : _ink, fontWeight: FontWeight.w700),
                    onSelected: (selected) {
                      vm.updateStatus(status);
                      setModalState(() {});
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Text('Payment Mode', style: TextStyle(fontFamily: _font, fontSize: 14, fontWeight: FontWeight.w800, color: Colors.grey)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['All', 'Online', 'Offline'].map((mode) {
                  final isSelected = vm.selectedMode == mode;
                  return ChoiceChip(
                    label: Text(mode),
                    selected: isSelected,
                    selectedColor: _navy.withValues(alpha: 0.2),
                    labelStyle: TextStyle(color: isSelected ? _navy : _ink, fontWeight: FontWeight.w700),
                    onSelected: (selected) {
                      vm.updateMode(mode);
                      setModalState(() {});
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        vm.clearAllFilters();
                        Navigator.pop(context);
                      },
                      child: const Text('Clear All',style: TextStyle(color: AppTheme.TextColor)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: _navy),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Apply Filters', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdownChip(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontFamily: _font, fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
          const SizedBox(width: 4),
          Icon(icon, size: 18, color: Colors.grey.shade600),
        ],
      ),
    );
  }

  Widget _buildTransactionCard(TransactionItem tx) {
    final status = tx.status.toLowerCase();
    final isSuccess = status == 'success' || status == 'completed';
    final isFailed = status == 'settled' || status == 'failed';
    final isPending = status.contains('pending');
    final Color statusColor = isSuccess ? _successColor : (isFailed ? _failedColor : _pendingColor);
    final String statusText = isSuccess ? 'Success' : (isFailed ? 'Failed' : (isPending ? 'Pending' : tx.status));
    
    // Check if we should navigate to choose payment method
    final bool isMissingPaymentMode = tx.paymentMode.isEmpty && (status.contains('pending') || status == 'pending');

    return _Pressable(
      onTap: () {
        if (isMissingPaymentMode) {
          final args = {
            ...tx.toJson(),
            'user_id': widget.userId,
          };
          Navigator.pushNamed(context, '/choose-payment-method', arguments: args);
        } else {
          Navigator.pushNamed(context, '/transaction-detail', arguments: tx.toJson());
        }
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade100),
          boxShadow: [
            BoxShadow(color: _navy.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 6)),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Name Highlight Container (Avatar Circle) - Using Primary Color (_navy) for all
            Builder(
              builder: (_) {
                final parts = tx.recipientName.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).take(2).toList();
                final initials = parts.isNotEmpty
                    ? parts.map((w) => w[0].toUpperCase()).join()
                    : 'TX';
                return Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: _navy,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontFamily: _font,
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(width: 14),
            // Middle Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isSuccess
                        ? 'Paid to'
                        : (isPending
                            ? 'Processing Transfer to'
                            : (isFailed ? 'Attempted Payment to' : 'Transfer to')),
                    style: const TextStyle(fontFamily: _font, color: _ink, fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tx.recipientName,
                    style: TextStyle(fontFamily: _font, color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('dd MMM yyyy').format(tx.createdAt),
                    style: TextStyle(fontFamily: _font, color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.w500),
                  ),

                ],
              ),
            ),
            const SizedBox(width: 10),
            // Right Side: Amount, Chevron, Status Pill
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${tx.currencySymbol} ${tx.recipientAmount.toStringAsFixed(0)}',
                  style: const TextStyle(fontFamily: _font, color: _ink, fontWeight: FontWeight.w900, fontSize: 16),
                ),
                const SizedBox(height: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.grey,
                  size: 20,
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSuccess ? const Color(0xFFE5F8E0) : (isFailed ? const Color(0xFFFEE2E2) : const Color(0xFFFFF1DB)),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        statusText,
                        style: TextStyle(
                          fontFamily: _font,
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        isSuccess ? Icons.check_rounded : (isFailed ? Icons.close_rounded : Icons.hourglass_top_rounded),
                        color: statusColor,
                        size: 12,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: _navy.withValues(alpha: 0.05), blurRadius: 20)]),
            child: Icon(Icons.receipt_long_rounded, color: Colors.grey[300], size: 32),
          ),
          const SizedBox(height: 20),
          const Text('No transactions found', style: TextStyle(fontFamily: _font, color: _ink, fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 6),
          Text('Try adjusting your filters', style: TextStyle(fontFamily: _font, color: Colors.grey[500], fontSize: 13, fontWeight: FontWeight.w500)),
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
