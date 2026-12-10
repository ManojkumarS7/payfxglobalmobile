import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:payfxglobal/models/user/user.dart';

import '../model/currency_model.dart';
import '../service/money_transfer_service.dart';
import 'package:payfxglobal/utils/redirection_helper.dart';

class MoneyTransferViewModel extends ChangeNotifier {
  final MoneyTransferService service;

  MoneyTransferViewModel({required this.service});

  User currentUser = User.empty();

  final senderController = TextEditingController();
  final recipientController = TextEditingController();

  final formatter = NumberFormat('#,##0', 'en_IN');

  bool hasSenderDetails = true;
  bool hasKycDocuments = true;
  bool isLoading = false;
  bool isPageLoading = true;
  bool isSendAmountValid = false;

  double senderAmount = 10000;
  double recipientAmount = 0;
  double exchangeRate = 0;
  double serviceCharge = 0;
  double gstAmount = 0;
  double tcsAmount = 0;

  List<Currency> currencies = [];
  Currency? selectedCurrency;

  // IBR Rate limits
  double? ibrTotalInrLimit;
  double? ibrUsdAmountLimit;
  String? amountErrorMessage;

  Future<void> initialize(Map<String, dynamic> userData) async {
    senderController.text = formatter.format(senderAmount);
    isSendAmountValid = senderAmount >= 10000;

    try {
      Map<String, dynamic> customerJson =
      userData['customer'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(userData['customer'])
          : {};

      if (customerJson.isEmpty || customerJson['pan_response'] == null) {
        customerJson = await service.fetchCustomerProfile();
      }

      if (customerJson.isNotEmpty) {
        final fullName = (
            customerJson['full_name'] ??
                customerJson['name'] ??
                customerJson['user_name'] ??
                ''
        ).toString().trim();

        currentUser = User(
          userId: int.tryParse(customerJson['id']?.toString() ?? '0') ?? 0,
          fullName: fullName.isEmpty ? 'User' : fullName,
          email: customerJson['email']?.toString() ?? '',
          mobile: (
              customerJson['mobile'] ??
                  customerJson['phone'] ??
                  customerJson['full_mobile'] ??
                  ''
          ).toString(),
          userName: customerJson['user_login']?.toString() ??
              customerJson['email']?.toString() ??
              '',
          nickName: '',
        );

        await fetchCurrencyData();
        await _fetchAndSetIbrLimits();

        if (currentUser.userId > 0) {
          hasSenderDetails =
          await service.checkSenderDetails(currentUser.userId);

          hasKycDocuments =
          await service.checkKycDocuments(currentUser.userId);
        }
      }
    } catch (e) {
      debugPrint('Money transfer init error: $e');
      // unawaited(
      //   ErrorReportService.instance.reportError(
      //     error: e,
      //     stackTrace: StackTrace.current,
      //     screen: 'Money Transfer',
      //     operation: 'initialize',
      //   ),
      // );
    } finally {
      isPageLoading = false;
      notifyListeners();
    }
  }

  Future<void> _fetchAndSetIbrLimits() async {
    try {
      final ibrData = await service.fetchIbrRate();
      if (ibrData.isNotEmpty) {
        ibrTotalInrLimit = double.tryParse(ibrData['total_inr']?.toString() ?? '');
        ibrUsdAmountLimit = double.tryParse(ibrData['usd_amount']?.toString() ?? '');
      }
    } catch (e) {
      // ignored
    }
  }

  Future<void> fetchCurrencyData() async {
    try {
      final data = await service.fetchSettings();

      if (data['success'] == true) {
        final List<dynamic> countriesData = data['countries'] ?? [];

        currencies = service.parseCurrencies(countriesData);

        final serviceRate = data['service_rate']?.toString() ?? '23.0';
        serviceCharge = double.tryParse(serviceRate) ?? 23.0;

        if (currencies.isNotEmpty) {
          selectedCurrency = currencies.firstWhere(
                (c) => c.code == 'USD',
            orElse: () => currencies.first,
          );

          await fetchExchangeRate(selectedCurrency!.code);
        }
      } else {
        // unawaited(
        //   ErrorReportService.instance.reportError(
        //     error: Exception('Fetch Currency Data API Error: ${data['message']}'),
        //     stackTrace: StackTrace.current,
        //     screen: 'Money Transfer',
        //     operation: 'fetch_currency_data',
        //   ),
        // );
      }
    } catch (e) {
      // unawaited(
      //   ErrorReportService.instance.reportError(
      //     error: e,
      //     stackTrace: StackTrace.current,
      //     screen: 'Money Transfer',
      //     operation: 'fetch_currency_data',
      //   ),
      // );
    }
  }

  Future<void> fetchExchangeRate(String currencyCode) async {
    try {
      final newRate = await service.fetchExchangeRate(currencyCode);
      if (newRate > 0 && newRate.isFinite) {
        exchangeRate = newRate;
        amountErrorMessage = null;
        calculateForward();
      }
    } catch (e) {
      debugPrint('Error fetching exchange rate: $e');
      if (exchangeRate == 0) {
        amountErrorMessage = 'Unable to fetch exchange rate for $currencyCode. Please check your connection.';
        isSendAmountValid = false;
        notifyListeners();
      }
    }
  }

  Future<void> changeCurrency(Currency? currency) async {
    if (currency == null) return;

    selectedCurrency = currency;
    notifyListeners();
    await fetchExchangeRate(currency.code);
  }

  void onSenderChanged(String value) {
    final cleanValue = value.replaceAll(',', '');

    if (cleanValue.isEmpty) {
      senderAmount = 0;
      calculateForward();
      return;
    }

    final number = int.tryParse(cleanValue);

    if (number != null) {
      final formatted = NumberFormat('#,##,##0', 'en_IN').format(number);

      senderController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );

      senderAmount = number.toDouble();
      calculateForward();
    }
  }

  void onRecipientChanged(String value) {
    recipientAmount = double.tryParse(value.replaceAll(',', '')) ?? 0;
    calculateReverse();
  }

  bool _validateLimits() {
    amountErrorMessage = null;

    if (selectedCurrency?.code == 'USD') {
      // For USD, only check the USD amount limit. Ignore INR limit.
      if (ibrUsdAmountLimit != null && recipientAmount > ibrUsdAmountLimit!) {
        amountErrorMessage = 'Maximum Amount\nMaximum allowable limit capped at USD ${ibrUsdAmountLimit!.toStringAsFixed(2)}.';
        isSendAmountValid = false;
        return false;
      }
    } else {
      // For other currencies, check the INR total limit.
      if (ibrTotalInrLimit != null && senderAmount > ibrTotalInrLimit!) {
        amountErrorMessage = 'Maximum Amount\nMaximum allowable limit capped at INR ${ibrTotalInrLimit!.toStringAsFixed(2)}.';
        isSendAmountValid = false;
        return false;
      }
    }

    isSendAmountValid = senderAmount >= 10000;
    if (!isSendAmountValid && senderAmount > 0) {
      amountErrorMessage = 'Minimum transfer amount is ₹10,000.';
    }
    return isSendAmountValid;
  }

  void calculateForward() {
    final send = senderAmount;

    if (send <= 0) {
      recipientAmount = 0;
      recipientController.text = '0.00';
      gstAmount = 0;
      tcsAmount = 0;
      isSendAmountValid = false;
      amountErrorMessage = null;
      notifyListeners();
      return;
    }

    final afterService = send - serviceCharge;
    final gst = calculateGST(afterService);
    final netAfterGst = afterService - gst;

    double tcs = 0;

    if (netAfterGst > 1000000) {
      tcs = (netAfterGst - 1000000) * 0.02;
    }

    final finalNet = netAfterGst - tcs;

    recipientAmount =
        (finalNet / (exchangeRate > 0 ? exchangeRate : 0.012))
            .roundToDouble();

    gstAmount = gst;
    tcsAmount = tcs;
    recipientController.text = recipientAmount.toStringAsFixed(2);
    
    _validateLimits();

    notifyListeners();
  }

  void calculateReverse() {
    final receive = recipientAmount;

    if (receive <= 0) {
      senderAmount = 0;
      senderController.text = '0.00';
      gstAmount = 0;
      tcsAmount = 0;
      isSendAmountValid = false;
      amountErrorMessage = null;
      notifyListeners();
      return;
    }

    final converted = receive * (exchangeRate > 0 ? exchangeRate : 0.012);
    final gst = calculateGST(converted);

    double tcs = 0;

    if (converted > 1000000) {
      tcs = (converted - 1000000) * 0.02;
    }

    senderAmount = (
        converted + gst + serviceCharge + tcs
    ).roundToDouble();

    gstAmount = gst;
    tcsAmount = tcs;
    senderController.text = senderAmount.toStringAsFixed(2);
    
    _validateLimits();

    notifyListeners();
  }

  double calculateGST(double amount) {
    double taxable = 0;

    if (amount <= 25000) {
      taxable = 250;
    } else if (amount <= 100000) {
      taxable = amount * 0.01;
    } else if (amount <= 1000000) {
      taxable = (100000 * 0.01) + ((amount - 100000) * 0.005);
    } else {
      taxable = (100000 * 0.01) +
          (900000 * 0.005) +
          ((amount - 1000000) * 0.0001);
    }

    return taxable * 0.18;
  }
  //
  // double get nostroCharge => senderAmount > 25000 ? 1500.0 : 0.0;

  Future<Map<String, dynamic>> continueTransfer() async {
    if (!_validateLimits()) {
       throw Exception(amountErrorMessage ?? 'Limit exceeded');
    }

    try {
      if (currentUser.userId > 0) {
        final detailRes = await service.getCustomerDetail(currentUser.userId);
        final customerData = detailRes['data'] is Map
            ? Map<String, dynamic>.from(detailRes['data'])
            : (detailRes['customer'] is Map ? Map<String, dynamic>.from(detailRes['customer']) : detailRes);

        final stepNo = RedirectionHelper.normalizeStepNo(customerData['step_no']);
        if (stepNo != 400) {
          return {
            'success': false,
            'step_no': stepNo,
            'message': 'KYC verification incomplete. Please complete your verification steps.',
          };
        }
      }
    } catch (e) {
      debugPrint('Error checking customer detail step_no: $e');
    }

    isLoading = true;
    notifyListeners();

    try {
      final response = await service.storeTransaction(
        user: currentUser,
        sendAmount: senderController.text.replaceAll(',', ''),
        recipientAmount: recipientController.text.replaceAll(',', ''),
        recipientCurrency: selectedCurrency?.code ?? 'USD',
        exchangeRate: exchangeRate,
        serviceCharge: serviceCharge,
        gstAmount: gstAmount,
        tcsAmount: tcsAmount,
        senderAmount: senderAmount,
      );

      print(response);

      final success = response['success'] == true || response['status'] == 'success';
      if (!success) {
        // final message = response['message']?.toString() ?? 'Store transaction failed';
        // unawaited(
        //   ErrorReportService.instance.reportError(
        //     error: Exception('Store Transaction API Error: $message'),
        //     stackTrace: StackTrace.current,
        //     screen: 'Money Transfer',
        //     operation: 'continue_transfer',
        //     method: 'POST',
        //   ),
        // );
      }
      return response;
    } catch (e) {
      print(e);
      // unawaited(
      //   ErrorReportService.instance.reportError(
      //     error: e,
      //     stackTrace: StackTrace.current,
      //     screen: 'Money Transfer',
      //     operation: 'continue_transfer',
      //     method: 'POST',
      //   ),
      // );
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    senderController.dispose();
    recipientController.dispose();
    super.dispose();
  }
}
