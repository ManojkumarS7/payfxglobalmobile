import 'package:flutter/material.dart';
import 'package:payfxglobal/main.dart';
import 'package:payfxglobal/services/api_service.dart';
import 'package:payfxglobal/widgets/app_snackbar.dart';
import 'package:payfxglobal/widgets/custom_loading_indicator.dart';
import 'package:payfxglobal/widgets/no_internet_banner.dart';
import '../../../services/app_services.dart';
import '../../../utils/app_theme.dart';
import '../service/transaction_recepient_service.dart';
import '../viewmodel/transaction_recepient_view_model.dart';

class TransactionReceiptScreen extends StatefulWidget {
  final Map<String, dynamic> transactionData;
  final String? apiKey;

  const TransactionReceiptScreen({
    super.key,
    required this.transactionData,
    this.apiKey,
  });

  @override
  State<TransactionReceiptScreen> createState() =>
      _TransactionReceiptScreenState();
}

class _TransactionReceiptScreenState extends State<TransactionReceiptScreen>
    with RouteAware {
  late TransactionReceiptViewModel vm;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // ---- Palette (Matched with Dashboard & AppTheme) ----
  static const Color _navy = AppTheme.PrimaryColor;
  static const Color _ink = Color(0xFF0E1527);
  static const Color _accent = Color(0xFFF9C63D);
  static const Color _bg = Color(0xFFF7F9FC);
  static const Color _border = Color(0xFFE2E8F0);
  static const String _font = 'Satoshi';

  @override
  void initState() {
    super.initState();
    ApiService.initializeApiKey();
    vm = TransactionReceiptViewModel(service: TransactionReceiptService());
    vm.init();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      routeObserver.subscribe(this, route);
    }
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map<String, dynamic>) {
      vm.setRouteData(args);
      if (vm.apiCalled) return;
      final userId = vm.toInt(args['user_id'] ?? args['customer_id']);
      final transactionId = vm.toInt(args['transaction_id']);
      final recipientId = vm.toInt(args['selected_recipient']);
      if (userId != null && transactionId != null && recipientId != null) {
        vm.apiCalled = true;
        vm.autoSelectRecipient(userId: userId, transactionId: transactionId, recipientId: recipientId);
      }
    }
  }

  @override
  void didPopNext() {
    vm.fetchRecipients(showLoading: true);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _searchController.dispose();
    vm.dispose();
    super.dispose();
  }

  String _cleanName(String? name) {
    if (name == null || name.isEmpty) return 'Unknown';
    final cleaned = name.replaceAll(RegExp(r'\(.*?\)'), '').trim();
    return cleaned.isEmpty ? name : cleaned;
  }

  String _getFlagAsset(String currencyCode) {
    switch (currencyCode.toUpperCase()) {
      case 'USD':
        return 'assets/flags/us.png';
      case 'EUR':
        return 'assets/flags/eu.png';
      case 'GBP':
        return 'assets/flags/gb.png';
      case 'AUD':
        return 'assets/flags/au.png';
      case 'CAD':
        return 'assets/flags/ca.png';
      case 'INR':
        return 'assets/flags/in.png';
      case 'AED':
        return 'assets/flags/ae.png';
      case 'SGD':
        return 'assets/flags/sg.png';
      case 'JPY':
        return 'assets/flags/jp.png';
      case 'NZD':
        return 'assets/flags/nz.png';
      default:
        return 'assets/flags/us.png';
    }
  }

  String _maskAccount(Map<String, dynamic> r) {
    final rawAcc = (r['account'] ?? r['account_number'] ?? r['accountNumber'] ?? r['iban'] ?? r['number'] ?? r['beneficiary_account'] ?? '').toString();
    if (rawAcc.isNotEmpty) {
      final digits = rawAcc.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.length >= 4) {
        return 'Account Ending ...${digits.substring(digits.length - 4)}';
      } else if (digits.isNotEmpty) {
        return 'Account Ending ...$digits';
      }
      return 'Account Ending ...$rawAcc';
    }
    return 'Account Ending ...4445';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: vm,
      builder: (context, _) {
        final data = vm.mergedData(widget.transactionData);
        final userId = data['user_id']?.toString() ?? '0';
        final apiKey = data['api_key']?.toString() ?? widget.apiKey ?? '';
        final sendAmount = vm.getSendAmount(data);
        final transactionId = data['transaction_id']?.toString() ?? '';

        return PopScope(
          canPop: true,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              Navigator.of(context).pushReplacementNamed('/dashboard', arguments: {'user_id': userId, 'api_key': apiKey});
            }
          },
          child: StreamBuilder<bool>(
            stream: networkService.internetStatus,
            initialData: true,
            builder: (context, snapshot) {
              final isConnected = snapshot.data ?? true;
              if (!isConnected) return NoInternetScreen(onRetry: () => vm.fetchRecipients(showLoading: true));

              int i = 0;
              return Scaffold(
                backgroundColor: _bg,
                appBar: AppBar(
                  backgroundColor: _bg,
                  elevation: 0,
                  centerTitle: false,
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _ink, size: 20),
                    onPressed: () {
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      } else {
                        Navigator.of(context).pushReplacementNamed('/dashboard', arguments: {'user_id': userId, 'api_key': apiKey});
                      }
                    },
                  ),
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recipients',
                        style: TextStyle(fontFamily: _font, fontSize: 20, fontWeight: FontWeight.w800, color: _ink, letterSpacing: -0.5),
                      ),
                      Text(
                        'Select or manage your beneficiaries',
                        style: TextStyle(fontFamily: _font, fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                body: SafeArea(
                  child: Stack(
                    children: [
                      RefreshIndicator(
                        onRefresh: () => vm.fetchRecipients(),
                        color: _navy,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _FadeSlide(
                                index: i++,
                                child: _buildAddRecipientCard(userId: userId, apiKey: apiKey, transactionId: transactionId, sendAmount: sendAmount),
                              ),
                              const SizedBox(height: 20),
                              _FadeSlide(index: i++, child: _buildSearchBar()),
                              const SizedBox(height: 16),
                              _FadeSlide(index: i++, child: _buildCategoryFilters()),
                              const SizedBox(height: 12),
                              _FadeSlide(index: i++, child: _buildCurrencyFilters()),
                              const SizedBox(height: 20),
                              _FadeSlide(
                                index: i++,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Saved Recipients', style: TextStyle(fontFamily: _font, fontSize: 16, fontWeight: FontWeight.w800, color: _ink)),
                                    Text('${vm.getFilteredRecipients(_searchQuery).length} available', style: TextStyle(fontFamily: _font, fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade600)),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              _FadeSlide(index: i++, child: _buildRecipientsList(userId: userId, apiKey: apiKey, sendAmount: sendAmount, transactionId: transactionId)),
                              const SizedBox(height: 32),
                              _FadeSlide(index: i++, child: _buildSecureFooterText()),
                              const SizedBox(height: 30),
                            ],
                          ),
                        ),
                      ),
                      if (vm.isLoading) const LoadingOverlay(),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [BoxShadow(color: _navy.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: TextSelectionTheme(
        data: TextSelectionThemeData(
          selectionColor: _navy.withValues(alpha: 0.25),
          selectionHandleColor: _navy,
          cursorColor: _navy,
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (v) => setState(() => _searchQuery = v),
          style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w600, color: _ink, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Search by name, account, email...',
            hintStyle: TextStyle(fontFamily: _font, color: Colors.grey.shade400, fontSize: 14, fontWeight: FontWeight.w500),
            prefixIcon: const Icon(Icons.search_rounded, color: _navy, size: 22),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18, color: Colors.grey),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryFilters() {
    final categories = ['All', 'Bank Accounts', 'Myself'];
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isActive = vm.activeCategoryFilter == cat;
          return _Pressable(
            onTap: () => vm.setCategoryFilter(cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isActive ? _navy : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isActive ? _navy : _border, width: 1.2),
              ),
              child: Text(
                cat,
                style: TextStyle(
                  fontFamily: _font,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isActive ? Colors.white : _ink,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCurrencyFilters() {
    final currencies = ['All', 'USD', 'EUR', 'GBP', 'AUD', 'CAD', 'INR'];
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: currencies.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final curr = currencies[index];
          final isActive = vm.activeCurrencyFilter == curr;
          return _Pressable(
            onTap: () => vm.setCurrencyFilter(curr),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isActive ? _accent.withValues(alpha: 0.25) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isActive ? _navy : _border, width: 1.2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (curr != 'All') ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(_getFlagAsset(curr), width: 16, height: 16, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.flag, size: 16)),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    curr,
                    style: TextStyle(
                      fontFamily: _font,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isActive ? _ink : Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAddRecipientCard({required String userId, required String apiKey, required String transactionId, required double sendAmount}) {
    return _Pressable(
      onTap: () async {
        final parsedTxnId = int.tryParse(transactionId);
        if (parsedTxnId == null || parsedTxnId == 0) {
          if (mounted) {
            AppSnackbar.show(
              context,
              'Session may have expired. Please go back and start the transaction again.',
              success: false,
            );
          }
          return;
        }
        await Navigator.pushNamed(
          context,
          '/payment-details',
          arguments: {
            'user_id': userId,
            'transaction_id': transactionId,
            'api_key': apiKey,
            'send_amount': sendAmount,
          },
        );
        if (mounted) {
          await vm.fetchRecipients(showLoading: true);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFFDF5), Color(0xFFFEF3C7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _accent, width: 1.5),
          boxShadow: [BoxShadow(color: _accent.withValues(alpha: 0.2), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.person_add_alt_1_rounded, color: _ink, size: 24),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Add New Recipient', style: TextStyle(fontFamily: _font, fontSize: 16, fontWeight: FontWeight.w900, color: _ink)),
                  SizedBox(height: 2),
                  Text('Bank account or your own account', style: TextStyle(fontFamily: _font, fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _navy,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.add_rounded, size: 18, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecipientsList({required String userId, required String apiKey, required double sendAmount, required String transactionId}) {
    final filtered = vm.getFilteredRecipients(_searchQuery);

    if (vm.recipients.isEmpty) return _emptyState('No recipients found', Icons.people_outline_rounded);
    if (filtered.isEmpty && _searchQuery.isNotEmpty) return _emptyState('No results for "$_searchQuery"', Icons.search_off_rounded);

    return Column(
      children: filtered.map((r) {
        final isSelected = vm.selectedRecipient == r['id'].toString();
        final name = _cleanName(r['name']?.toString());
        final method = (r['method'] ?? 'Bank Account').toString();
        final currency = (r['currency'] ?? 'USD').toString().toUpperCase();
        final maskedAcc = _maskAccount(r);
        final isMyself = method.toLowerCase().contains('myself') || method.toLowerCase().contains('self') || name.toLowerCase().contains('myself');

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: _Pressable(
            onTap: () {
              if (name.isEmpty || name == 'null') {
                AppSnackbar.show(context, 'Incomplete recipient info', success: false);
                return;
              }
              _showRecipientActionDialog(recipient: Map<String, dynamic>.from(r), userId: userId, apiKey: apiKey, sendAmount: sendAmount, transactionId: transactionId);
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isSelected ? _navy : _border, width: isSelected ? 2 : 1),
                boxShadow: [BoxShadow(color: _navy.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      // Avatar badge (Bank icon or Person icon)
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isMyself ? const Color(0xFFFFF3CD) : _bg,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: isMyself
                            ? const Icon(Icons.person_rounded, color: Color(0xFF856404), size: 24)
                            : const Icon(Icons.account_balance_rounded, color: _navy, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800, fontSize: 16, color: _ink)),
                            const SizedBox(height: 3),
                            Text(maskedAcc, style: TextStyle(fontFamily: _font, fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(height: 1, color: _border.withValues(alpha: 0.5)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _navy.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(method, style: const TextStyle(fontFamily: _font, fontSize: 10, fontWeight: FontWeight.w700, color: _navy)),
                      ),
                      const Spacer(),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _emptyState(String text, IconData icon) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: _border)),
        child: Column(children: [Icon(icon, size: 48, color: Colors.grey.shade300), const SizedBox(height: 16), Text(text, style: const TextStyle(fontFamily: _font, color: Colors.grey, fontWeight: FontWeight.w700))]),
      );

  void _showRecipientActionDialog({required Map<String, dynamic> recipient, required String userId, required String apiKey, required double sendAmount, required String transactionId}) {
    final reasonName = vm.getReasonName(recipient);
    final name = _cleanName(recipient['name']?.toString());
    final tcsRate = vm.resolveTcsRateFromReasonName(reasonName.toLowerCase(), recipient: recipient);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(name, style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w900, color: _ink)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dialogInfo(Icons.account_balance_rounded, 'Method: ${recipient['method'] ?? "Bank Transfer"}'),
            _dialogInfo(Icons.numbers_rounded, 'Account: ${_maskAccount(recipient)}'),
            if (sendAmount >= 1000000) ...[
              const SizedBox(height: 16),
              _buildTcsChip(tcsRate, sendAmount),
            ],
          ],
        ),
        actions: [
          Column(
            children: [
              _Pressable(
                onTap: () { Navigator.pop(ctx); _navigateToSummary(recipient, userId, apiKey, sendAmount, tcsRate); },
                child: Container(width: double.infinity, height: 48, alignment: Alignment.center, decoration: BoxDecoration(color: _navy, borderRadius: BorderRadius.circular(24)), child: const Text('Confirm & Proceed', style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w800, color: Colors.white))),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await Navigator.pushNamed(
                        context,
                        '/payment-details-update',
                        arguments: {
                          'user_id': userId,
                          'transaction_id': transactionId,
                          'selected_recipient': recipient['id'],
                          'api_key': apiKey,
                          'send_amount': sendAmount,
                        },
                      );
                      if (mounted) {
                        await vm.fetchRecipients(showLoading: true);
                      }
                    },
                    child: const Text('Edit', style: TextStyle(fontFamily: _font, color: _navy, fontWeight: FontWeight.w800)),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showDeleteConfirm(recipient);
                    },
                    child: const Text('Delete', style: TextStyle(fontFamily: _font, color: Colors.redAccent, fontWeight: FontWeight.w800)),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel', style: TextStyle(fontFamily: _font, color: Colors.grey, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dialogInfo(IconData icon, String text) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [Icon(icon, size: 16, color: Colors.grey), const SizedBox(width: 10), Expanded(child: Text(text, style: TextStyle(fontFamily: _font, fontSize: 14, color: Colors.grey.shade700, fontWeight: FontWeight.w600)))]));

  Widget _buildTcsChip(double rate, double amount) {
    final tcs = vm.calculateExactTcs(totalAmount: amount, rate: rate, transactionData: widget.transactionData);
    final color = rate == 0 ? Colors.green : (rate == 0.02 ? Colors.blue : Colors.orange);
    final label = rate == 0 ? 'No TCS (Education Loan)' : 'TCS @ ${(rate * 100).toInt()}%: ₹${tcs.toStringAsFixed(2)}';
    return Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: 0.3))), child: Row(children: [Icon(Icons.account_balance_wallet_rounded, size: 16, color: color), const SizedBox(width: 8), Expanded(child: Text(label, style: TextStyle(fontFamily: _font, fontSize: 12, fontWeight: FontWeight.w800, color: color)))]));
  }

  Widget _buildSecureFooterText() => Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: const Color(0xFFE5F8E0), borderRadius: BorderRadius.circular(20)), child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.lock_outline_rounded, size: 14, color: Color(0xFF0F7B4F)), SizedBox(width: 8), Text('100% secure & encrypted', style: TextStyle(fontFamily: _font, fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF0F7B4F)))])));

  Future<void> _navigateToSummary(Map<String, dynamic> recipient, String userId, String apiKey, double sendAmount, double tcsRate) async {
    final success = await vm.selectRecipientForPayment(userId: userId, transactionData: widget.transactionData, recipient: recipient);
    if (!mounted) return;
    if (!success) {
      AppSnackbar.show(context, 'Failed to select recipient', success: false);
      return;
    }
    final tcs = vm.calculateExactTcs(totalAmount: sendAmount, rate: tcsRate, transactionData: widget.transactionData);
    final reasonName = vm.getReasonName(recipient);
    final args = { ...widget.transactionData, ...vm.responseData ?? {}, 'selected_recipient': recipient['id'], 'api_key': apiKey, 'reason': reasonName, 'reason_id': recipient['reason'] ?? recipient['purpose_id'], 'tcs_rate': tcsRate, 'tcs_amount': tcs, 'tcs_percent': (tcsRate * 100).toStringAsFixed(0), 'tcs_label': tcsRate == 0 ? 'No TCS' : 'TCS @ ${(tcsRate * 100).toInt()}%' };
    if (mounted) {
      await Navigator.pushNamed(context, '/payment-summary', arguments: args);
      if (mounted) {
        await vm.fetchRecipients(showLoading: true);
      }
    }
  }

  void _showDeleteConfirm(Map<String, dynamic> recipient) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Delete Beneficiary', style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w900)),
        content: const Text('Are you sure you want to remove this recipient?', style: TextStyle(fontFamily: _font)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(fontFamily: _font, color: Colors.grey))),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await vm.deleteRecipient(recipient);
              if (mounted) {
                if (ok) {
                  AppSnackbar.show(context, 'Deleted successfully', success: true);
                } else {
                  AppSnackbar.show(context, 'Failed to delete recipient', success: false);
                }
                await vm.fetchRecipients(showLoading: true);
              }
            },
            child: const Text('Delete', style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w800, color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}

class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(color: Colors.black.withValues(alpha: 0.2), child: const Center(child: CustomLoadingIndicator()));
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
      duration: Duration(milliseconds: 400 + index * 90),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(opacity: value.clamp(0.0, 1.0), child: Transform.translate(offset: Offset(0, 20 * (1 - value)), child: child)),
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
      child: AnimatedScale(scale: _down ? 0.97 : 1, duration: const Duration(milliseconds: 120), curve: Curves.easeOut, child: widget.child),
    );
  }
}
