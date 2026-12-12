import 'dart:convert';
import 'package:delivery/core/services/local_storage.dart';
import 'package:delivery/data/datasource/remote/linkapi.dart';
import 'package:delivery/data/model/order_wellet_model.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class DeliveryWalletController extends GetxController {
  double? _serverAmountToHandOver;
  List<OrderWeeletModel> _ordersLog = [];

  bool _isLoading = false;
  String? _errorMessage;

  List<OrderWeeletModel> get ordersLog => _ordersLog;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalOrdersCount => _ordersLog.length;

  double get totalPaidToRestaurants {
    return _ordersLog.fold(
      0.0,
      (sum, order) => sum + order.amountOwed,
    );
  }

  double get amountToHandOver => _serverAmountToHandOver ?? totalPaidToRestaurants;

  @override
  void onInit() {
    super.onInit();
    fetchWalletData();
  }

  Future<void> fetchWalletData() async {
    _isLoading = true;
    _errorMessage = null;
    update();

    try {
      final userId = LocalStorage.getUserId();
      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };
      final token = LocalStorage.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http
          .get(
            Uri.parse('${AppLink.walletInfo}/$userId/wallet-info'),
            headers: headers,
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        if (data['amountToHandOver'] != null) {
          _serverAmountToHandOver = (data['amountToHandOver'] as num).toDouble();
        } else if (data['totalAmountOwed'] != null) {
          _serverAmountToHandOver = (data['totalAmountOwed'] as num).toDouble();
        } else if (data['data'] != null && data['data']['amountToHandOver'] != null) {
          _serverAmountToHandOver = (data['data']['amountToHandOver'] as num).toDouble();
        } else if (data['data'] != null && data['data']['totalAmountOwed'] != null) {
          _serverAmountToHandOver = (data['data']['totalAmountOwed'] as num).toDouble();
        } else {
          _serverAmountToHandOver = null;
        }

        List? rawOrders;
        if (data['ordersLog'] is List) {
          rawOrders = data['ordersLog'];
        } else if (data['data'] != null && data['data']['ordersLog'] is List) {
          rawOrders = data['data']['ordersLog'];
        } else if (data['data'] != null && data['data']['orders'] is List) {
          rawOrders = data['data']['orders'];
        } else if (data['orders'] is List) {
          rawOrders = data['orders'];
        }

        if (rawOrders != null && rawOrders.isNotEmpty) {
          _ordersLog = rawOrders
              .map((item) => OrderWeeletModel.fromJson(Map<String, dynamic>.from(item)))
              .toList();
        } else {
          _ordersLog = [];
        }
      } else {
        _errorMessage = 'Server data fetch failed: ${response.statusCode}';
      }
    } catch (e) {
      _errorMessage = 'Network error: $e';
    } finally {
      _isLoading = false;
      update();
    }
  }

}