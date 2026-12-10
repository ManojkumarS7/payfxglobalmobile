import 'dart:async';
import 'package:flutter/material.dart';
import '../service/transaction_history_service.dart';
import '../transaction_item/transaction_item.dart';
import '../../../services/error_report_service.dart';

class TransactionHistoryViewModel extends ChangeNotifier {
  final TransactionHistoryApiService apiService;

  TransactionHistoryViewModel({
    required this.apiService,
  });

  List<TransactionItem> transactions = [];

  String searchQuery = '';
  String selectedFilter = 'All';

  bool isLoading = false;
  bool isRefreshing = false;

  String? errorMessage;

  final List<String> filters = [
    'All',
    'Success',
    'Pending',
    'Failed',
  ];

  /// The list of transactions after applying the 48-hour expiration rule
  List<TransactionItem> get _baseFilteredTransactions {
    final now = DateTime.now();
    return transactions.where((tx) {
      final isFinal = tx.status == 'success' || 
                     tx.status == 'settled' || 
                     tx.status == 'failed';
      
      if (isFinal) return true;

      final difference = now.difference(tx.createdAt);
      // Hide if more than 48 hours and not completed (success/settled/failed)
      if (difference.inHours >= 48) {
        return false;
      }
      return true;
    }).toList();
  }

  String? selectedMonth;
  String? selectedCategory;
  String selectedStatus = 'All';
  String selectedMode = 'All';

  List<TransactionItem> get filteredTransactions {
    var filtered = _baseFilteredTransactions;

    // Month filter
    if (selectedMonth != null && selectedMonth!.isNotEmpty && selectedMonth != 'All Months') {
      final months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
      final monthIndex = months.indexOf(selectedMonth!) + 1;
      if (monthIndex > 0) {
        filtered = filtered.where((e) => e.createdAt.month == monthIndex).toList();
      }
    }

    // Category filter
    if (selectedCategory != null && selectedCategory != 'All Categories') {
      final cat = selectedCategory!.toLowerCase();
      filtered = filtered.where((e) => e.paymentMode.toLowerCase().contains(cat)).toList();
    }

    // Status filter
    if (selectedStatus != 'All' && selectedStatus != 'All Statuses') {
      if (selectedStatus == 'Failed') {
        filtered = filtered.where((e) => e.status == 'settled' || e.status == 'failed').toList();
      } else if (selectedStatus == 'Pending') {
        filtered = filtered.where((e) => e.status == 'pending' || e.status.contains('pending')).toList();
      } else if (selectedStatus == 'Success') {
        filtered = filtered.where((e) => e.status == 'success' || e.status == 'completed').toList();
      } else {
        filtered = filtered.where((e) => e.status == selectedStatus.toLowerCase()).toList();
      }
    }

    // Mode filter
    if (selectedMode != 'All' && selectedMode != 'All Modes') {
      final m = selectedMode.toLowerCase();
      filtered = filtered.where((e) => e.paymentMode.toLowerCase().contains(m)).toList();
    }

    if (searchQuery.isNotEmpty) {
      filtered = filtered
          .where(
            (e) => e.recipientName
                .toLowerCase()
                .contains(searchQuery.toLowerCase()),
          )
          .toList();
    }

    return filtered;
  }

  int get successCount {
    return _baseFilteredTransactions.where((e) => e.status == 'success').length;
  }

  int get pendingCount {
    return _baseFilteredTransactions.where((e) => e.status == 'pending' || e.status.contains('pending')).length;
  }

  int get failedCount {
    return _baseFilteredTransactions
        .where((e) => e.status == 'settled' || e.status == 'failed')
        .length;
  }

  Future<void> fetchTransactions({
    required int userId,
  }) async {
    try {
      isLoading = true;
      errorMessage = null;
      notifyListeners();

      transactions = await apiService.fetchTransactions(
        userId: userId,
      );
    } catch (e, stackTrace) {
      errorMessage = 'Something went wrong';
      transactions = [];

      unawaited(
        ErrorReportService.instance.reportError(
          error: e,
          stackTrace: stackTrace,
          screen: 'Transaction History',
          operation: 'fetch_transactions',
        ),
      );
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshTransactions({
    required int userId,
  }) async {
    try {
      isRefreshing = true;
      notifyListeners();

      transactions = await apiService.fetchTransactions(
        userId: userId,
      );
    } catch (e, stackTrace) {
      errorMessage = 'Something went wrong';
      unawaited(
        ErrorReportService.instance.reportError(
          error: e,
          stackTrace: stackTrace,
          screen: 'Transaction History',
          operation: 'refresh_transactions',
        ),
      );
    } finally {
      isRefreshing = false;
      notifyListeners();
    }
  }

  void updateSearchQuery(String value) {
    searchQuery = value;
    notifyListeners();
  }

  void updateFilter(String value) {
    selectedFilter = value;
    notifyListeners();
  }

  void updateMonth(String? month) {
    selectedMonth = month == 'All Months' ? null : month;
    notifyListeners();
  }

  void updateCategory(String? category) {
    selectedCategory = category == 'All Categories' ? null : category;
    notifyListeners();
  }

  void updateStatus(String status) {
    selectedStatus = status;
    notifyListeners();
  }

  void updateMode(String mode) {
    selectedMode = mode;
    notifyListeners();
  }

  void clearAllFilters() {
    selectedMonth = null;
    selectedCategory = null;
    selectedStatus = 'All';
    selectedMode = 'All';
    searchQuery = '';
    notifyListeners();
  }
}
